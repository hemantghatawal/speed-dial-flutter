import 'dart:convert';

import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

/// Everything a backup file contains.
class BackupData {
  const BackupData({
    required this.contacts,
    required this.order,
    this.preferences,
    this.exportedAt,
  });

  final List<SpeedDialContact> contacts;
  final List<String> order;
  final UserPreferences? preferences;
  final DateTime? exportedAt;
}

/// Versioned JSON encoding of a Speed Dial backup. Timestamps are ISO-8601
/// so the file is plain, portable JSON.
class BackupCodec {
  const BackupCodec();

  static const int version = 1;

  String encode(BackupData data) {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'speed_dial',
      'version': version,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'contacts': [
        for (final contact in data.contacts)
          {
            'id': contact.id,
            ...contact.toMap(),
            'lastCalledAt': contact.lastCalledAt?.toUtc().toIso8601String(),
          },
      ],
      'order': data.order,
      if (data.preferences != null) 'preferences': data.preferences!.toMap(),
    });
  }

  BackupData decode(String source) {
    final Object? root;
    try {
      root = jsonDecode(source);
    } on FormatException {
      throw const ValidationException('Not a valid JSON file');
    }
    if (root is! Map || root['app'] != 'speed_dial') {
      throw const ValidationException('Not a Speed Dial backup file');
    }
    final fileVersion = (root['version'] as num?)?.toInt() ?? 0;
    if (fileVersion > version) {
      throw const ValidationException(
          'This backup was made by a newer version of the app');
    }
    final contacts = <SpeedDialContact>[];
    for (final entry in (root['contacts'] as List? ?? const [])) {
      if (entry is! Map) continue;
      final map = Map<String, dynamic>.from(entry);
      final id = map['id'] as String?;
      if (id == null || id.isEmpty) continue;
      final contact = SpeedDialContact.fromMap(id, map);
      if (contact.phoneNumbers.isNotEmpty) contacts.add(contact);
    }
    if (contacts.isEmpty) {
      throw const ValidationException('Backup contains no contacts');
    }
    final prefsMap = root['preferences'];
    return BackupData(
      contacts: contacts,
      order: (root['order'] as List? ?? const []).whereType<String>().toList(),
      preferences: prefsMap is Map
          ? UserPreferences.fromMap(Map<String, dynamic>.from(prefsMap))
          : null,
      exportedAt: DateTime.tryParse(root['exportedAt'] as String? ?? ''),
    );
  }
}
