import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the app-lock PIN as a salted SHA-256 hash in platform secure
/// storage (Android Keystore / iOS Keychain). Device-local by design — the
/// PIN is never synced, so a leaked cloud account can't unlock the app.
class PinRepository {
  const PinRepository([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  static const _saltKey = 'appLock.salt';
  static const _hashKey = 'appLock.hash';

  Future<bool> hasPin() async => await _storage.read(key: _hashKey) != null;

  Future<void> setPin(String pin) async {
    final salt = _randomSalt();
    await _storage.write(key: _saltKey, value: salt);
    await _storage.write(key: _hashKey, value: _hash(pin, salt));
  }

  Future<bool> verify(String pin) async {
    final salt = await _storage.read(key: _saltKey);
    final stored = await _storage.read(key: _hashKey);
    if (salt == null || stored == null) return false;
    return _hash(pin, salt) == stored;
  }

  Future<void> clear() async {
    await _storage.delete(key: _saltKey);
    await _storage.delete(key: _hashKey);
  }

  static String _hash(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  static String _randomSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }
}
