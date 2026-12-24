import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/features/auth/data/firebase_auth_repository.dart';
import 'package:speed_dial/core/config/firebase_status.dart';
import 'package:speed_dial/features/auth/domain/app_user.dart';
import 'package:speed_dial/features/auth/domain/auth_repository.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  final firestore = FirebaseFirestore.instance;
  // Offline persistence is the sync engine: reads serve from disk cache and
  // writes queue + replay automatically on reconnect.
  firestore.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  return firestore;
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(
    FirebaseAuth.instance,
    ref.watch(firestoreProvider),
  ),
);

/// Source of truth for who is signed in. Drives router redirects and scopes
/// every user-data provider. Short-circuits when Firebase isn't configured
/// so an unconfigured checkout (and widget tests) never touch Firebase.
final authStateProvider = StreamProvider<AppUser?>((ref) {
  if (!ref.watch(firebaseReadyProvider)) return Stream.value(null);
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// Convenience: current uid or null. Data providers watch this so they
/// rebuild on account switch.
final currentUidProvider = Provider<String?>(
  (ref) => ref.watch(authStateProvider).value?.uid,
);

/// Imperative sign-in/out with busy state for the UI.
class AuthController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> signInWithGoogle() async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      state = AsyncError(e, st);
      return false;
    }
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).signOut();
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<void>>(AuthController.new);
