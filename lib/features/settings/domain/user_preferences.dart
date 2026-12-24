import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;

enum CardShape { rounded, circle, squircle }

enum AvatarSize { small, medium, large }

enum CardBackground { solid, tinted }

/// All synced user preferences. Persisted twice: as JSON in SharedPreferences
/// (instant boot, no theme flash) and as a merge-written Firestore document
/// (cross-device sync).
@immutable
class UserPreferences {
  const UserPreferences({
    this.themeMode = ThemeMode.system,
    this.accentColor, // null = dynamic color (Material You)
    this.columns = 3,
    this.cardShape = CardShape.rounded,
    this.avatarSize = AvatarSize.large,
    this.cardBackground = CardBackground.tinted,
    this.showNames = true,
    this.showNumbers = false,
  });

  final ThemeMode themeMode;
  final int? accentColor;

  final int columns; // 1–3
  final CardShape cardShape;
  final AvatarSize avatarSize;
  final CardBackground cardBackground;
  final bool showNames;
  final bool showNumbers;

  static const int minColumns = 1;
  static const int maxColumns = 3;

  UserPreferences copyWith({
    ThemeMode? themeMode,
    int? Function()? accentColor,
    int? columns,
    CardShape? cardShape,
    AvatarSize? avatarSize,
    CardBackground? cardBackground,
    bool? showNames,
    bool? showNumbers,
  }) {
    return UserPreferences(
      themeMode: themeMode ?? this.themeMode,
      // Wrapped in a closure so callers can explicitly set null (= dynamic).
      accentColor: accentColor != null ? accentColor() : this.accentColor,
      columns: (columns ?? this.columns).clamp(minColumns, maxColumns),
      cardShape: cardShape ?? this.cardShape,
      avatarSize: avatarSize ?? this.avatarSize,
      cardBackground: cardBackground ?? this.cardBackground,
      showNames: showNames ?? this.showNames,
      showNumbers: showNumbers ?? this.showNumbers,
    );
  }

  Map<String, dynamic> toMap() => {
    'appearance': {'themeMode': themeMode.name, 'accentColor': accentColor},
    'grid': {
      'columns': columns,
      'cardShape': cardShape.name,
      'avatarSize': avatarSize.name,
      'cardBackground': cardBackground.name,
      'showNames': showNames,
      'showNumbers': showNumbers,
    },
  };

  factory UserPreferences.fromMap(Map<String, dynamic> map) {
    final appearance = _section(map, 'appearance');
    final grid = _section(map, 'grid');
    const defaults = UserPreferences();
    return UserPreferences(
      themeMode:
          _enumByName(ThemeMode.values, appearance['themeMode']) ??
          defaults.themeMode,
      accentColor: (appearance['accentColor'] as num?)?.toInt(),
      columns: ((grid['columns'] as num?)?.toInt() ?? defaults.columns).clamp(
        minColumns,
        maxColumns,
      ),
      cardShape:
          _enumByName(CardShape.values, grid['cardShape']) ??
          defaults.cardShape,
      avatarSize:
          _enumByName(AvatarSize.values, grid['avatarSize']) ??
          defaults.avatarSize,
      cardBackground:
          _enumByName(CardBackground.values, grid['cardBackground']) ??
          defaults.cardBackground,
      showNames: (grid['showNames'] as bool?) ?? defaults.showNames,
      showNumbers: (grid['showNumbers'] as bool?) ?? defaults.showNumbers,
    );
  }

  static Map<String, dynamic> _section(Map<String, dynamic> map, String key) {
    final value = map[key];
    return value is Map ? Map<String, dynamic>.from(value) : const {};
  }

  static T? _enumByName<T extends Enum>(List<T> values, Object? name) =>
      values.where((v) => v.name == name).firstOrNull;

  @override
  bool operator ==(Object other) =>
      other is UserPreferences &&
      other.themeMode == themeMode &&
      other.accentColor == accentColor &&
      other.columns == columns &&
      other.cardShape == cardShape &&
      other.avatarSize == avatarSize &&
      other.cardBackground == cardBackground &&
      other.showNames == showNames &&
      other.showNumbers == showNumbers;

  @override
  int get hashCode => Object.hash(
    themeMode,
    accentColor,
    columns,
    cardShape,
    avatarSize,
    cardBackground,
    showNames,
    showNumbers,
  );
}
