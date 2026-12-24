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
      columns: 1,
      cardShape: CardShape.squircle,
      avatarSize: AvatarSize.small,
      cardBackground: CardBackground.solid,
      showNames: false,
      showNumbers: true,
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
    expect(restored.themeMode, ThemeMode.system);
  });

  test('copyWith clamps columns and can clear accent', () {
    const prefs = UserPreferences(accentColor: 0xFF000000);
    expect(prefs.copyWith(columns: 1).columns, UserPreferences.minColumns);
    expect(prefs.copyWith(columns: 9).columns, UserPreferences.maxColumns);
    expect(prefs.copyWith(accentColor: () => null).accentColor, isNull);
  });

  test('old list and four-column backups migrate to the new grid', () {
    final prefs = UserPreferences.fromMap({
      'grid': {'columns': 4, 'layout': 'list'},
      'appearance': {'fontScale': 1.5},
    });
    expect(prefs.columns, 3);
    expect(prefs.toMap()['grid'], isNot(contains('layout')));
    expect(prefs.toMap()['appearance'], isNot(contains('fontScale')));
  });

  test('tolerates a completely empty map', () {
    expect(UserPreferences.fromMap(const {}), const UserPreferences());
  });
}
