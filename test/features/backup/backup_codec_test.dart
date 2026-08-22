import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';

import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/features/backup/data/backup_codec.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/features/speed_dial/domain/contact_label.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

void main() {
  const codec = BackupCodec();

  SpeedDialContact contact(String id, String name) => SpeedDialContact(
        id: id,
        displayName: name,
        nickname: 'Nick-$name',
        phoneNumbers: const [
          ContactPhone(
              label: 'mobile', number: '+91 98765 43210', normalized: '+919876543210'),
          ContactPhone(label: 'home', number: '011 234', normalized: '011234'),
        ],
        preferredNumber: '+919876543210',
        labels: const {ContactLabel.family, ContactLabel.emergency},
        notes: 'call sundays',
        isFavorite: true,
        callCount: 7,
        lastCalledAt: DateTime.utc(2026, 7, 1, 12, 30),
      );

  group('BackupCodec', () {
    test('round-trips contacts, order and preferences', () {
      final data = BackupData(
        contacts: [contact('a', 'Mom'), contact('b', 'Dad')],
        order: const ['b', 'a'],
        preferences: const UserPreferences(
          themeMode: ThemeMode.dark,
          columns: 4,
          showNumbers: true,
        ),
      );

      final decoded = codec.decode(codec.encode(data));

      expect(decoded.contacts.length, 2);
      final mom = decoded.contacts.singleWhere((c) => c.id == 'a');
      expect(mom.displayName, 'Mom');
      expect(mom.nickname, 'Nick-Mom');
      expect(mom.phoneNumbers.length, 2);
      expect(mom.preferredNumber, '+919876543210');
      expect(mom.labels, {ContactLabel.family, ContactLabel.emergency});
      expect(mom.notes, 'call sundays');
      expect(mom.isFavorite, isTrue);
      expect(mom.callCount, 7);
      expect(mom.lastCalledAt, DateTime.utc(2026, 7, 1, 12, 30));
      expect(decoded.order, ['b', 'a']);
      expect(decoded.preferences?.themeMode, ThemeMode.dark);
      expect(decoded.preferences?.columns, 4);
      expect(decoded.preferences?.showNumbers, isTrue);
      expect(decoded.exportedAt, isNotNull);
    });

    test('rejects non-JSON input', () {
      expect(() => codec.decode('not json'),
          throwsA(isA<ValidationException>()));
    });

    test('rejects foreign JSON files', () {
      expect(() => codec.decode('{"app": "other", "contacts": []}'),
          throwsA(isA<ValidationException>()));
    });

    test('rejects newer backup versions', () {
      expect(
        () => codec.decode(
            '{"app": "speed_dial", "version": 99, "contacts": [{"id": "x"}]}'),
        throwsA(isA<ValidationException>()),
      );
    });

    test('skips malformed entries but keeps valid ones', () {
      final json = codec.encode(
        BackupData(contacts: [contact('a', 'Mom')], order: const ['a']),
      );
      // Splice a bogus entry into an otherwise valid file.
      final tampered = json.replaceFirst(
          '"contacts": [', '"contacts": [ {"id": ""}, "garbage", ');
      final decoded = codec.decode(tampered);
      expect(decoded.contacts.length, 1);
      expect(decoded.contacts.single.id, 'a');
    });
  });
}
