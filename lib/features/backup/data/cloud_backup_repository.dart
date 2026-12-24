import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/features/speed_dial/data/firestore_speed_dial_repository.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

class CloudBackup {
  CloudBackup(this.contacts, this.preferences) {
    if (contacts.isEmpty) {
      throw const ValidationException('Add a contact before backing up.');
    }
    if (order.toSet().length != contacts.length ||
        contacts.any(
          (c) =>
              c.id.isEmpty ||
              c.id.contains('/') ||
              c.displayName.trim().isEmpty ||
              c.preferredNumber.isEmpty ||
              !c.phoneNumbers.any((p) => p.normalized == c.preferredNumber),
        )) {
      throw const ValidationException(
        'Invalid contacts. Nothing was replaced.',
      );
    }
  }

  final List<SpeedDialContact> contacts;
  final UserPreferences preferences;
  List<String> get order => contacts.map((c) => c.id).toList();
  int get photoCount => contacts.where((c) => c.portrait(null) != null).length;

  factory CloudBackup.capture(
    List<SpeedDialContact> ordered,
    UserPreferences prefs,
    Map<String, Uint8List> photos,
  ) {
    return CloudBackup([
      for (final contact in ordered)
        contact.customPhoto != null
            ? contact
            : contact.copyWith(restoredPhoto: photos[contact.preferredNumber]),
    ], prefs);
  }

  Map<String, dynamic> get metadata => {
    'version': 1,
    'order': order,
    'preferences': preferences.toMap(),
    'photoCount': photoCount,
  };

  // Never apply a partial snapshot, even if only one portrait is missing.
  factory CloudBackup.decode(
    Map<String, dynamic> meta,
    Map<String, Map<String, dynamic>> entries,
  ) {
    const invalid = ValidationException(
      'Incomplete backup. Nothing was replaced.',
    );
    final ids = meta['order'];
    final prefs = meta['preferences'];
    if (meta['version'] != 1 ||
        ids is! List ||
        prefs is! Map ||
        prefs['grid'] is! Map ||
        prefs['appearance'] is! Map ||
        ids.length != entries.length ||
        ids.any((id) => id is! String || !entries.containsKey(id))) {
      throw invalid;
    }
    final result = CloudBackup([
      for (final id in ids.cast<String>()) readContact(id, entries[id]!),
    ], UserPreferences.fromMap(Map<String, dynamic>.from(prefs)));
    if (result.photoCount != meta['photoCount']) throw invalid;
    return result;
  }
}

typedef BackupStatus = ({DateTime? savedAt, int contacts, int photos});

class CloudBackupRepository {
  CloudBackupRepository(this.db, String uid)
    : user = db.collection('users').doc(uid);
  final FirebaseFirestore db;
  final DocumentReference<Map<String, dynamic>> user;
  static const server = GetOptions(source: Source.server);
  CollectionReference<Map<String, dynamic>> get archive =>
      user.collection('backup');

  Stream<BackupStatus?> watchStatus() =>
      archive.doc('latest').snapshots().map((doc) {
        final data = doc.data();
        if (data == null) return null;
        return (
          savedAt: (data['savedAt'] as Timestamp?)?.toDate(),
          contacts: (data['order'] as List).length,
          photos: data['photoCount'] as int,
        );
      });

  Future<void> save(CloudBackup backup) =>
      db.runTransaction<void>((transaction) async {
        final previous = await transaction.get(archive.doc('latest'));
        final oldOrder = previous.data()?['order'] as List? ?? const [];
        final keep = backup.order.toSet();
        for (final id in oldOrder.cast<String>()) {
          if (!keep.contains(id)) transaction.delete(archive.doc('entry_$id'));
        }
        for (final contact in backup.contacts) {
          transaction.set(
            archive.doc('entry_${contact.id}'),
            writeContact(contact),
          );
        }
        transaction.set(archive.doc('latest'), {
          ...backup.metadata,
          'savedAt': FieldValue.serverTimestamp(),
        });
      });

  Future<CloudBackup> load() async {
    final snapshot = await archive.get(server);
    final data = {for (final doc in snapshot.docs) doc.id: doc.data()};
    final meta = data.remove('latest');
    if (meta == null) throw const ValidationException('No cloud backup found.');
    return CloudBackup.decode(meta, {
      for (final entry in data.entries)
        if (entry.key.startsWith('entry_')) entry.key.substring(6): entry.value,
    });
  }

  Future<void> restore(CloudBackup backup) async {
    final live = user.collection('speedDial');
    final existing = await live.get(server);
    final batch = db.batch();
    final keep = backup.order.toSet();
    for (final doc in existing.docs) {
      if (!keep.contains(doc.id)) batch.delete(doc.reference);
    }
    for (final contact in backup.contacts) {
      batch.set(live.doc(contact.id), {
        ...writeContact(contact),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    final settings = user.collection('settings');
    batch.set(settings.doc('ordering'), {
      'order': backup.order,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(settings.doc('preferences'), {
      ...backup.preferences.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}
