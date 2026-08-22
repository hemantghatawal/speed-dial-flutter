import 'package:flutter/material.dart';

/// Fixed label set (mirrored by the Firestore security rules).
enum ContactLabel {
  family('family', 'Family', Icons.home_rounded, Color(0xFF43A047)),
  friends('friends', 'Friends', Icons.emoji_people_rounded, Color(0xFF1E88E5)),
  work('work', 'Work', Icons.work_rounded, Color(0xFF8E24AA)),
  emergency('emergency', 'Emergency', Icons.emergency_rounded, Color(0xFFE53935));

  const ContactLabel(this.id, this.displayName, this.icon, this.color);

  final String id;
  final String displayName;
  final IconData icon;
  final Color color;

  static ContactLabel? fromId(String id) =>
      values.where((l) => l.id == id).firstOrNull;
}
