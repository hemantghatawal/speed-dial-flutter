import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';

final contactColorsProvider = Provider<Map<String, Color>>((ref) {
  final contacts = ref.watch(orderedContactsProvider).value ?? const [];
  return contactColors(contacts.map((contact) => contact.id));
});

// Resolve collisions in ID order so dragging a card never changes its color.
Map<String, Color> contactColors(Iterable<String> ids) {
  final result = <String, Color>{};
  final used = <int>{};
  for (final id in ids.toSet().toList()..sort()) {
    final seed = id.codeUnits.fold(
      0,
      (value, unit) => (value * 31 + unit) & 0x7fffffff,
    );
    final random = Random(seed);
    while (true) {
      final hue = random.nextDouble() * 360;
      final saturation = 0.38 + random.nextDouble() * 0.29;
      var lightness = 0.33 + random.nextDouble() * 0.16;
      var color = HSLColor.fromAHSL(1, hue, saturation, lightness).toColor();
      // Keep white initials readable, including on yellow and green tiles.
      while (color.computeLuminance() > 0.18) {
        lightness -= 0.02;
        color = HSLColor.fromAHSL(1, hue, saturation, lightness).toColor();
      }
      if (used.add(color.toARGB32())) {
        result[id] = color;
        break;
      }
    }
  }
  return result;
}

Color initialsColor(WidgetRef ref, String id) =>
    ref.watch(contactColorsProvider.select((colors) => colors[id])) ??
    contactColors([id])[id]!;
