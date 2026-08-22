import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/storage/shared_preferences_provider.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

/// Contacts ordered by most recent call. Derived from the synced call
/// metadata, so history follows the user across devices for free.
final recentlyCalledProvider = Provider<AsyncValue<List<SpeedDialContact>>>(
  (ref) => ref.watch(speedDialContactsProvider).whenData(
        (contacts) => contacts.where((c) => c.lastCalledAt != null).toList()
          ..sort((a, b) => b.lastCalledAt!.compareTo(a.lastCalledAt!)),
      ),
);

/// Contacts ordered by call count.
final mostCalledProvider = Provider<AsyncValue<List<SpeedDialContact>>>(
  (ref) => ref.watch(speedDialContactsProvider).whenData(
        (contacts) => contacts.where((c) => c.callCount > 0).toList()
          ..sort((a, b) => b.callCount.compareTo(a.callCount)),
      ),
);

/// Last 10 search queries, device-local.
class RecentSearchesNotifier extends Notifier<List<String>> {
  static const _key = 'recentSearches.v1';
  static const _max = 10;

  @override
  List<String> build() =>
      ref.watch(sharedPreferencesProvider).getStringList(_key) ?? const [];

  void add(String query) {
    final q = query.trim();
    if (q.length < 2) return;
    final next = [q, ...state.where((s) => s.toLowerCase() != q.toLowerCase())]
        .take(_max)
        .toList();
    state = next;
    ref.read(sharedPreferencesProvider).setStringList(_key, next);
  }

  void clear() {
    state = const [];
    ref.read(sharedPreferencesProvider).remove(_key);
  }
}

final recentSearchesProvider =
    NotifierProvider<RecentSearchesNotifier, List<String>>(
        RecentSearchesNotifier.new);
