import 'package:flutter/foundation.dart';

/// Minimal signed-in user snapshot used by the UI.
@immutable
class AppUser {
  const AppUser({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoUrl,
  });

  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;

  String get firstName =>
      displayName.trim().split(RegExp(r'\s+')).firstOrNull ?? displayName;
}
