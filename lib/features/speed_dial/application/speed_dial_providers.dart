import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/services/phone_number_service.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/speed_dial/data/firestore_speed_dial_repository.dart';
import 'package:speed_dial/features/speed_dial/domain/contact_label.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_repository.dart';

final phoneNumberServiceProvider = Provider<PhoneNumberService>(
  (ref) => const PhoneNumberService(),
);

final speedDialRepositoryProvider = Provider<SpeedDialRepository>(
  (ref) => FirestoreSpeedDialRepository(ref.watch(firestoreProvider)),
);

final orderingRepositoryProvider = Provider<OrderingRepository>(
  (ref) => FirestoreOrderingRepository(ref.watch(firestoreProvider)),
);

/// Raw contact stream, scoped to the signed-in user. Firestore's offline
/// persistence makes this the offline-capable source of truth.
final speedDialContactsProvider = StreamProvider<List<SpeedDialContact>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(speedDialRepositoryProvider).watchContacts(uid);
});

final contactOrderProvider = StreamProvider<List<String>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(orderingRepositoryProvider).watchOrder(uid);
});

/// Applies the ordering array to the contact set, tolerating drift between
/// the two documents (adds racing a reorder, deletes, stale ids).
List<SpeedDialContact> reconcileOrder(
  List<SpeedDialContact> contacts,
  List<String> order,
) {
  final byId = {for (final c in contacts) c.id: c};
  final ordered = <SpeedDialContact>[for (final id in order) ?byId.remove(id)];
  // Anything not covered by the ordering doc goes to the end, oldest first,
  // so two racing adds resolve deterministically on both devices.
  final leftover = byId.values.toList()
    ..sort((a, b) {
      final at = a.createdAt, bt = b.createdAt;
      if (at == null || bt == null) return a.shownName.compareTo(b.shownName);
      return at.compareTo(bt);
    });
  return ordered..addAll(leftover);
}

/// The grid's base list: contacts in user-defined order.
final orderedContactsProvider = Provider<AsyncValue<List<SpeedDialContact>>>((
  ref,
) {
  final contacts = ref.watch(speedDialContactsProvider);
  final order = ref.watch(contactOrderProvider);
  if (contacts is AsyncError) {
    return AsyncError(contacts.error!, StackTrace.current);
  }
  if (contacts.isLoading || order.isLoading) return const AsyncLoading();
  return AsyncData(reconcileOrder(contacts.value ?? [], order.value ?? []));
});

/// One contact by id (details/editor screens).
final contactByIdProvider = Provider.family<SpeedDialContact?, String>(
  (ref, id) => ref
      .watch(speedDialContactsProvider)
      .value
      ?.where((c) => c.id == id)
      .firstOrNull,
);

class SearchFilterState {
  const SearchFilterState({
    this.query = '',
    this.labels = const {},
    this.favoritesOnly = false,
  });

  final String query;
  final Set<ContactLabel> labels;
  final bool favoritesOnly;

  bool get isActive => query.isNotEmpty || labels.isNotEmpty || favoritesOnly;

  SearchFilterState copyWith({
    String? query,
    Set<ContactLabel>? labels,
    bool? favoritesOnly,
  }) => SearchFilterState(
    query: query ?? this.query,
    labels: labels ?? this.labels,
    favoritesOnly: favoritesOnly ?? this.favoritesOnly,
  );
}

class SearchFilterNotifier extends Notifier<SearchFilterState> {
  @override
  SearchFilterState build() => const SearchFilterState();

  void setQuery(String query) => state = state.copyWith(query: query.trim());

  void clearCategories() => state = SearchFilterState(query: state.query);

  void toggleLabel(ContactLabel label) {
    final labels = {...state.labels};
    labels.contains(label) ? labels.remove(label) : labels.add(label);
    state = state.copyWith(labels: labels);
  }

  void toggleFavoritesOnly() =>
      state = state.copyWith(favoritesOnly: !state.favoritesOnly);

  void clear() => state = const SearchFilterState();
}

final searchFilterProvider =
    NotifierProvider<SearchFilterNotifier, SearchFilterState>(
      SearchFilterNotifier.new,
    );

/// What the home screen actually renders: order ⊕ search ⊕ filters.
final visibleContactsProvider = Provider<AsyncValue<List<SpeedDialContact>>>((
  ref,
) {
  final base = ref.watch(orderedContactsProvider);
  final filter = ref.watch(searchFilterProvider);
  final phones = ref.watch(phoneNumberServiceProvider);
  return base.whenData((contacts) {
    if (!filter.isActive) return contacts;
    final query = filter.query.toLowerCase();
    return contacts.where((c) {
      if (filter.favoritesOnly && !c.isFavorite) return false;
      if (filter.labels.isNotEmpty && !filter.labels.any(c.labels.contains)) {
        return false;
      }
      if (query.isEmpty) return true;
      return c.displayName.toLowerCase().contains(query) ||
          (c.nickname?.toLowerCase().contains(query) ?? false) ||
          c.phoneNumbers.any((p) => phones.matches(p.normalized, query));
    }).toList();
  });
});
