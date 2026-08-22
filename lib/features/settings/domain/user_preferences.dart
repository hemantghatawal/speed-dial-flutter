import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;

enum GridLayout { grid, list }

enum CardShape { rounded, circle, squircle }

enum CardSize { compact, regular, large }

enum AvatarSize { small, medium, large }

enum CardBackground { solid, tinted, labelColor }

/// All synced user preferences. Persisted twice: as JSON in SharedPreferences
/// (instant boot, no theme flash) and as a merge-written Firestore document
/// (cross-device sync).
@immutable
class UserPreferences {
  const UserPreferences({
    this.themeMode = ThemeMode.system,
    this.accentColor, // null = dynamic color (Material You)
    this.fontScale = 1.0,
    this.columns = 3,
    this.layout = GridLayout.grid,
    this.cardShape = CardShape.rounded,
    this.cardSize = CardSize.regular,
    this.avatarSize = AvatarSize.large,
    this.cardBackground = CardBackground.tinted,
    this.showNames = true,
    this.showNumbers = false,
    this.confirmBeforeCall = false,
    this.haptics = true,
    this.animations = true,
  });

  final ThemeMode themeMode;
  final int? accentColor;
  final double fontScale;

  final int columns; // 2–4
  final GridLayout layout;
  final CardShape cardShape;
  final CardSize cardSize;
  final AvatarSize avatarSize;
  final CardBackground cardBackground;
  final bool showNames;
  final bool showNumbers;

  final bool confirmBeforeCall;
  final bool haptics;
  final bool animations;

  static const int minColumns = 2;
  static const int maxColumns = 4;

  UserPreferences copyWith({
    ThemeMode? themeMode,
    int? Function()? accentColor,
    double? fontScale,
    int? columns,
    GridLayout? layout,
    CardShape? cardShape,
    CardSize? cardSize,
    AvatarSize? avatarSize,
    CardBackground? cardBackground,
    bool? showNames,
    bool? showNumbers,
    bool? confirmBeforeCall,
    bool? haptics,
    bool? animations,
  }) {
    return UserPreferences(
      themeMode: themeMode ?? this.themeMode,
      // Wrapped in a closure so callers can explicitly set null (= dynamic).
      accentColor: accentColor != null ? accentColor() : this.accentColor,
      fontScale: fontScale ?? this.fontScale,
      columns: (columns ?? this.columns).clamp(minColumns, maxColumns),
      layout: layout ?? this.layout,
      cardShape: cardShape ?? this.cardShape,
      cardSize: cardSize ?? this.cardSize,
      avatarSize: avatarSize ?? this.avatarSize,
      cardBackground: cardBackground ?? this.cardBackground,
      showNames: showNames ?? this.showNames,
      showNumbers: showNumbers ?? this.showNumbers,
      confirmBeforeCall: confirmBeforeCall ?? this.confirmBeforeCall,
      haptics: haptics ?? this.haptics,
      animations: animations ?? this.animations,
    );
  }

  Map<String, dynamic> toMap() => {
        'appearance': {
          'themeMode': themeMode.name,
          'accentColor': accentColor,
          'fontScale': fontScale,
        },
        'grid': {
          'columns': columns,
          'layout': layout.name,
          'cardShape': cardShape.name,
          'cardSize': cardSize.name,
          'avatarSize': avatarSize.name,
          'cardBackground': cardBackground.name,
          'showNames': showNames,
          'showNumbers': showNumbers,
        },
        'behavior': {
          'confirmBeforeCall': confirmBeforeCall,
          'haptics': haptics,
          'animations': animations,
        },
      };

  factory UserPreferences.fromMap(Map<String, dynamic> map) {
    final appearance = _section(map, 'appearance');
    final grid = _section(map, 'grid');
    final behavior = _section(map, 'behavior');
    const defaults = UserPreferences();
    return UserPreferences(
      themeMode: _enumByName(ThemeMode.values, appearance['themeMode']) ??
          defaults.themeMode,
      accentColor: (appearance['accentColor'] as num?)?.toInt(),
      fontScale:
          ((appearance['fontScale'] as num?)?.toDouble() ?? defaults.fontScale)
              .clamp(0.8, 1.5),
      columns: ((grid['columns'] as num?)?.toInt() ?? defaults.columns)
          .clamp(minColumns, maxColumns),
      layout: _enumByName(GridLayout.values, grid['layout']) ?? defaults.layout,
      cardShape:
          _enumByName(CardShape.values, grid['cardShape']) ?? defaults.cardShape,
      cardSize:
          _enumByName(CardSize.values, grid['cardSize']) ?? defaults.cardSize,
      avatarSize: _enumByName(AvatarSize.values, grid['avatarSize']) ??
          defaults.avatarSize,
      cardBackground:
          _enumByName(CardBackground.values, grid['cardBackground']) ??
              defaults.cardBackground,
      showNames: (grid['showNames'] as bool?) ?? defaults.showNames,
      showNumbers: (grid['showNumbers'] as bool?) ?? defaults.showNumbers,
      confirmBeforeCall: (behavior['confirmBeforeCall'] as bool?) ??
          defaults.confirmBeforeCall,
      haptics: (behavior['haptics'] as bool?) ?? defaults.haptics,
      animations: (behavior['animations'] as bool?) ?? defaults.animations,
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
      other.fontScale == fontScale &&
      other.columns == columns &&
      other.layout == layout &&
      other.cardShape == cardShape &&
      other.cardSize == cardSize &&
      other.avatarSize == avatarSize &&
      other.cardBackground == cardBackground &&
      other.showNames == showNames &&
      other.showNumbers == showNumbers &&
      other.confirmBeforeCall == confirmBeforeCall &&
      other.haptics == haptics &&
      other.animations == animations;

  @override
  int get hashCode => Object.hash(
        themeMode,
        accentColor,
        fontScale,
        columns,
        layout,
        cardShape,
        cardSize,
        avatarSize,
        cardBackground,
        showNames,
        showNumbers,
        confirmBeforeCall,
        haptics,
        animations,
      );
}
