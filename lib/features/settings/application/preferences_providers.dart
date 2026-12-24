import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/storage/shared_preferences_provider.dart';
import 'package:speed_dial/core/utils/debouncer.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/settings/data/preferences_repository.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/core/config/firebase_status.dart';

final preferencesRepositoryProvider = Provider<PreferencesRepository>(
  (ref) => PreferencesRepository(
    ref.watch(sharedPreferencesProvider),
    // Local-only mode when Firebase isn't configured (fresh checkout, tests).
    ref.watch(firebaseReadyProvider) ? ref.watch(firestoreProvider) : null,
  ),
);

final _remotePreferencesProvider = StreamProvider<UserPreferences?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(preferencesRepositoryProvider).watchRemote(uid);
});

/// Preference state machine:
///   boot        → local cache (synchronous, no flash)
///   remote emit → adopt + refresh local cache (other device changed something)
///   user edit   → state + local immediately, Firestore merge debounced
/// No echo loop: adopting a remote value never writes back to Firestore, and
/// our own remote write round-trips to an identical value (== short-circuits).
class PreferencesNotifier extends Notifier<UserPreferences> {
  final _remoteDebouncer = Debouncer(const Duration(seconds: 1));

  @override
  UserPreferences build() {
    final repo = ref.watch(preferencesRepositoryProvider);
    ref.listen(_remotePreferencesProvider, (_, next) {
      final remote = next.value;
      if (remote != null && remote != state) {
        state = remote;
        repo.saveLocal(remote);
      }
    });
    return repo.loadLocal();
  }

  void applyRestored(UserPreferences restored) {
    _remoteDebouncer.dispose();
    state = restored;
    ref.read(preferencesRepositoryProvider).saveLocal(restored);
  }

  void update(UserPreferences Function(UserPreferences) change) {
    final next = change(state);
    if (next == state) return;
    state = next;
    final repo = ref.read(preferencesRepositoryProvider);
    repo.saveLocal(next);
    final uid = ref.read(currentUidProvider);
    if (uid != null) {
      _remoteDebouncer(() => repo.saveRemote(uid, next));
    }
  }
}

final preferencesProvider =
    NotifierProvider<PreferencesNotifier, UserPreferences>(
      PreferencesNotifier.new,
    );
