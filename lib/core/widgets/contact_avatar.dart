import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Circular avatar that falls back to colored initials when no photo exists.
/// The fallback color is derived from the name so it is stable per contact.
class ContactAvatar extends StatelessWidget {
  const ContactAvatar({
    super.key,
    required this.displayName,
    this.photo,
    this.initialsBackground,
    this.radius = 28,
  });

  final String displayName;
  final Uint8List? photo;
  final double radius;
  final Color? initialsBackground;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (photo != null && photo!.isNotEmpty) {
      return CircleAvatar(radius: radius, backgroundImage: MemoryImage(photo!));
    }
    final hue = (displayName.hashCode % 360).abs().toDouble();
    final bg = HSLColor.fromAHSL(
      1,
      hue,
      0.45,
      Theme.of(context).brightness == Brightness.dark ? 0.35 : 0.75,
    ).toColor();
    return CircleAvatar(
      radius: radius,
      backgroundColor: initialsBackground ?? bg,
      child: Text(
        initials(displayName),
        style: TextStyle(
          fontSize: radius * 0.7,
          fontWeight: FontWeight.w600,
          color: initialsBackground == null ? scheme.onSurface : Colors.white,
        ),
      ),
    );
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }
}
