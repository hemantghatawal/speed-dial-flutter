import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:speed_dial/features/settings/domain/user_preferences.dart';

/// Dual persistence for preferences:
///  - SharedPreferences: read synchronously at boot so the first frame uses
///    the right theme/columns (no flash of defaults).
///  - Firestore (`users/{uid}/settings/preferences`): merge-written for
///    cross-device sync; field-level merge means two devices editing
///    different settings don't clobber each other.
class PreferencesRepository {
  PreferencesRepository(this._local, this._firestore);

  final SharedPreferences _local;

  /// Null when Firebase isn't configured — the repository then works in
  /// local-only mode (remote sync becomes a no-op).
  final FirebaseFirestore? _firestore;

  static const _localKey = 'prefs.v1';

  UserPreferences loadLocal() {
    final raw = _local.getString(_localKey);
    if (raw == null) return const UserPreferences();
    try {
      return UserPreferences.fromMap(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return const UserPreferences();
    }
  }

  Future<void> saveLocal(UserPreferences prefs) =>
      _local.setString(_localKey, jsonEncode(prefs.toMap()));

  DocumentReference<Map<String, dynamic>>? _doc(String uid) => _firestore
      ?.collection('users')
      .doc(uid)
      .collection('settings')
      .doc('preferences');

  Stream<UserPreferences?> watchRemote(String uid) {
    final doc = _doc(uid);
    if (doc == null) return Stream.value(null);
    return doc.snapshots().map((snapshot) {
      final data = snapshot.data();
      return data == null ? null : UserPreferences.fromMap(data);
    });
  }

  Future<void> saveRemote(String uid, UserPreferences prefs) async {
    await _doc(uid)?.set(
      prefs.toMap()..['updatedAt'] = FieldValue.serverTimestamp(),
      SetOptions(merge: true),
    );
  }
}
