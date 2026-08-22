import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';

import 'package:speed_dial/features/settings/domain/user_preferences.dart';

void main() {
  test('defaults are sane', () {
    const prefs = UserPreferences();
    expect(prefs.columns, 3);
    expect(prefs.themeMode, ThemeMode.system);
    expect(prefs.accentColor, isNull); // dynamic color
    expect(prefs.showNames, isTrue);
  });

  test('round-trips through map', () {
    const prefs = UserPreferences(
      themeMode: ThemeMode.dark,
      accentColor: 0xFF00897B,
      fontScale: 1.2,
      columns: 4,
      layout: GridLayout.list,
      cardShape: CardShape.squircle,
      cardSize: CardSize.large,
      avatarSize: AvatarSize.small,
      cardBackground: CardBackground.labelColor,
      showNames: false,
      showNumbers: true,
      confirmBeforeCall: true,
      haptics: false,
      animations: false,
    );
    final restored = UserPreferences.fromMap(prefs.toMap());
    expect(restored, prefs);
  });

  test('clamps out-of-range values from a hostile document', () {
    final restored = UserPreferences.fromMap({
      'grid': {'columns': 99},
      'appearance': {'fontScale': 9.0, 'themeMode': 'disco'},
    });
    expect(restored.columns, UserPreferences.maxColumns);
    expect(restored.fontScale, 1.5);
    expect(restored.themeMode, ThemeMode.system);
  });

  test('copyWith clamps columns and can clear accent', () {
    const prefs = UserPreferences(accentColor: 0xFF000000);
    expect(prefs.copyWith(columns: 1).columns, UserPreferences.minColumns);
    expect(prefs.copyWith(columns: 9).columns, UserPreferences.maxColumns);
    expect(prefs.copyWith(accentColor: () => null).accentColor, isNull);
  });

  test('tolerates a completely empty map', () {
    expect(UserPreferences.fromMap(const {}), const UserPreferences());
  });
}
