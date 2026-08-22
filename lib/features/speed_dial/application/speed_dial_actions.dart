import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/core/utils/debouncer.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

/// All speed dial mutations. Reads are latency-compensated by Firestore, so
/// the streams above update instantly and no manual optimistic overlay is
/// needed.
class SpeedDialActions {
  SpeedDialActions(this._ref);

  final Ref _ref;
  final _uuid = const Uuid();
  final _orderDebouncer = Debouncer(const Duration(milliseconds: 400));

  String get _uid {
    final uid = _ref.read(currentUidProvider);
    if (uid == null) throw const AuthException('Not signed in');
    return uid;
  }

  /// Creates the entry and appends it to the grid order (2 writes).
  Future<SpeedDialContact> add(SpeedDialContact draft) async {
    final contact = draft.id.isEmpty ? _withNewId(draft) : draft;
    await _ref.read(speedDialRepositoryProvider).upsert(_uid, contact);
    final order = _currentOrder();
    if (!order.contains(contact.id)) {
      await _ref
          .read(orderingRepositoryProvider)
          .setOrder(_uid, [...order, contact.id]);
    }
    return contact;
  }

  Future<void> update(SpeedDialContact contact) =>
      _ref.read(speedDialRepositoryProvider).upsert(_uid, contact);

  /// Deletes and returns what is needed for undo (contact + its position).
  Future<(SpeedDialContact, int)> delete(SpeedDialContact contact) async {
    final order = _currentOrder();
    final position = order.indexOf(contact.id);
    await _ref.read(speedDialRepositoryProvider).delete(_uid, contact.id);
    if (position >= 0) {
      await _ref
          .read(orderingRepositoryProvider)
          .setOrder(_uid, [...order]..remove(contact.id));
    }
    return (contact, position);
  }

  Future<void> restore(SpeedDialContact contact, int position) async {
    await _ref.read(speedDialRepositoryProvider).upsert(_uid, contact);
    final order = [..._currentOrder()]..remove(contact.id);
    order.insert(position.clamp(0, order.length), contact.id);
    await _ref.read(orderingRepositoryProvider).setOrder(_uid, order);
  }

  /// Persists a full new order. Debounced so a drag session costs one write.
  void setOrder(List<String> contactIds) {
    final uid = _uid;
    _orderDebouncer(
      () => _ref.read(orderingRepositoryProvider).setOrder(uid, contactIds),
    );
  }

  Future<void> toggleFavorite(SpeedDialContact contact) =>
      update(contact.copyWith(isFavorite: !contact.isFavorite));

  /// Fire-and-forget usage logging; errors are ignored (a failed counter
  /// write must never surface during a call).
  void logCall(SpeedDialContact contact) {
    final uid = _ref.read(currentUidProvider);
    if (uid == null) return;
    _ref
        .read(speedDialRepositoryProvider)
        .logCall(uid, contact.id)
        .ignore();
  }

  List<String> _currentOrder() {
    final ordered = _ref.read(orderedContactsProvider).value ?? const [];
    return ordered.map((c) => c.id).toList();
  }

  SpeedDialContact _withNewId(SpeedDialContact draft) => SpeedDialContact(
        id: _uuid.v4(),
        displayName: draft.displayName,
        nickname: draft.nickname,
        phoneNumbers: draft.phoneNumbers,
        preferredNumber: draft.preferredNumber,
        labels: draft.labels,
        notes: draft.notes,
        isFavorite: draft.isFavorite,
      );
}

final speedDialActionsProvider = Provider<SpeedDialActions>(SpeedDialActions.new);
