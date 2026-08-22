import 'package:speed_dial/features/auth/domain/app_user.dart';

abstract interface class AuthRepository {
  /// Emits the current user, null when signed out. First event resolves the
  /// splash screen.
  Stream<AppUser?> authStateChanges();

  AppUser? get currentUser;

  Future<AppUser> signInWithGoogle();

  /// Signs out and disconnects Google so the account chooser shows again.
  Future<void> signOut();
}
