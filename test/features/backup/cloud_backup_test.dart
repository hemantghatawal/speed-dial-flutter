import 'dart:typed_data';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/features/backup/data/cloud_backup_repository.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/features/speed_dial/data/firestore_speed_dial_repository.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

void main() {
  SpeedDialContact contact(String id) => SpeedDialContact(
    id: id,
    displayName: 'Name $id',
    preferredNumber: '55501$id',
    phoneNumbers: [
      ContactPhone(number: '55501$id', normalized: '55501$id', label: 'mobile'),
    ],
  );
  const prefs = UserPreferences(columns: 2, showNumbers: true);
  final photo = Uint8List.fromList([1, 2, 3, 4]);
  test('custom portrait wins, survives restore and can be removed', () async {
    final db = FakeFirebaseFirestore();
    final repo = CloudBackupRepository(db, 'one');
    final live = FirestoreSpeedDialRepository(db);
    final custom = Uint8List.fromList([9, 8, 7]);
    final entry = contact('01').copyWith(customPhoto: () => custom);
    await repo.save(CloudBackup.capture([entry], prefs, {'5550101': photo}));
    final backup = await repo.load();
    expect(backup.photoCount, 1);
    await repo.restore(backup);
    final restored = (await live.watchContacts('one').first).single;
    expect(restored.portrait(photo), custom);
    await live.upsert('one', restored.copyWith(customPhoto: () => null));
    expect(
      (await live.watchContacts('one').first).single.portrait(photo),
      photo,
    );
  });

  CloudBackup sample() => CloudBackup.capture(
    [contact('02'), contact('01')],
    prefs,
    {
      '5550102': photo,
      '99999': Uint8List.fromList([9]),
    },
  );
  test(
    'round trip restores only selected contacts, portraits, order and appearance',
    () async {
      final db = FakeFirebaseFirestore();
      final repo = CloudBackupRepository(db, 'one');
      await repo.save(sample());
      await expectLater(
        CloudBackupRepository(db, 'two').load(),
        throwsA(isA<ValidationException>()),
      );
      final live = FirestoreSpeedDialRepository(db);
      await live.upsert('one', contact('03'));
      final backup = await repo.load();
      expect(backup.order, ['02', '01']);
      expect(backup.photoCount, 1);
      expect(backup.preferences, prefs);
      await repo.restore(backup);
      final restored = await live.watchContacts('one').first;
      expect(restored.map((c) => c.id), unorderedEquals(['01', '02']));
      expect(restored.singleWhere((c) => c.id == '02').restoredPhoto, photo);
      expect(
        await FirestoreOrderingRepository(db).watchOrder('one').first,
        backup.order,
      );
      final settings = await db.doc('users/one/settings/preferences').get();
      expect(UserPreferences.fromMap(settings.data()!), prefs);
      await live.delete('one', '02');
      expect((await repo.load()).order, backup.order);
    },
  );
  test(
    'new snapshot removes old entries and preserves restored photos without device access',
    () async {
      final repo = CloudBackupRepository(FakeFirebaseFirestore(), 'one');
      await repo.save(sample());
      final first = (await repo.load()).contacts.first;
      await repo.save(CloudBackup.capture([first], prefs, {}));
      expect((await repo.load()).contacts.single.restoredPhoto, photo);
      expect((await repo.archive.get()).docs.length, 2);
    },
  );
  test('missing snapshot entries prevent destructive restoration', () async {
    final repo = CloudBackupRepository(FakeFirebaseFirestore(), 'one');
    await repo.save(sample());
    await repo.archive.doc('entry_02').delete();
    await expectLater(repo.load(), throwsA(isA<ValidationException>()));
    expect(() => CloudBackup([], prefs), throwsA(isA<ValidationException>()));
  });
}
