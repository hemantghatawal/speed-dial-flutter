import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:google_sign_in/google_sign_in.dart';

import 'package:speed_dial/core/config/app_config.dart';
import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/features/auth/domain/app_user.dart';
import 'package:speed_dial/features/auth/domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._firestore);

  final fb.FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static bool _googleInitialized = false;

  @override
  Stream<AppUser?> authStateChanges() =>
      _auth.authStateChanges().map(_toAppUser);

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  @override
  Future<AppUser> signInWithGoogle() async {
    try {
      final google = GoogleSignIn.instance;
      if (!_googleInitialized) {
        await google.initialize(
          serverClientId: AppConfig.googleServerClientId,
        );
        _googleInitialized = true;
      }
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthException('Google did not return an ID token');
      }
      final credential = fb.GoogleAuthProvider.credential(idToken: idToken);
      final result = await _auth.signInWithCredential(credential);
      final user = _toAppUser(result.user);
      if (user == null) throw const AuthException();
      await _ensureUserDoc(user);
      return user;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthException.cancelled();
      }
      throw AuthException('Google sign-in failed (${e.code.name})');
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(e.message ?? 'Authentication failed');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.disconnect();
    } catch (_) {
      // Disconnect is best-effort; Firebase sign-out below is what matters.
    }
    await _auth.signOut();
    // Local Firestore cache of the previous account must not leak to the
    // next one on a shared device.
    await _firestore.terminate();
    await _firestore.clearPersistence();
  }

  /// Creates/refreshes the profile doc (`users/{uid}`) on every sign-in.
  Future<void> _ensureUserDoc(AppUser user) async {
    await _firestore.collection('users').doc(user.uid).set({
      'displayName': user.displayName,
      'email': user.email,
      'photoUrl': user.photoUrl,
      'lastLoginAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
      'schemaVersion': 1,
    }, SetOptions(mergeFields: [
      'displayName',
      'email',
      'photoUrl',
      'lastLoginAt',
      'schemaVersion',
    ]));
  }

  AppUser? _toAppUser(fb.User? user) {
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      displayName: user.displayName ?? user.email ?? 'User',
      email: user.email ?? '',
      photoUrl: user.photoURL,
    );
  }
}
