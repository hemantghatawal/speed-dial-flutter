import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_repository.dart';

SpeedDialContact readContact(String id, Map<String, dynamic> data) {
  final contact = SpeedDialContact.fromMap(id, data);
  final photo = data['photo'];
  final custom = data['customPhoto'];
  return contact.copyWith(
    restoredPhoto: photo is Blob ? photo.bytes : null,
    customPhoto: () => custom is Blob ? custom.bytes : null,
  );
}

Map<String, dynamic> writeContact(SpeedDialContact contact) => {
  ...contact.toMap(),
  if (contact.restoredPhoto case final bytes?) 'photo': Blob(bytes),
  if (contact.customPhoto case final bytes?) 'customPhoto': Blob(bytes),
  'createdAt': ?contact.createdAt,
};

class FirestoreSpeedDialRepository implements SpeedDialRepository {
  FirestoreSpeedDialRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _firestore.collection('users').doc(uid).collection('speedDial');

  @override
  Stream<List<SpeedDialContact>> watchContacts(String uid) {
    // Keep unchanged portraits identical so Flutter can reuse decoded images.
    final contacts = <String, SpeedDialContact>{};
    return _collection(uid).snapshots().map((snapshot) {
      for (final change in snapshot.docChanges) {
        final doc = change.doc;
        if (change.type == DocumentChangeType.removed) {
          contacts.remove(doc.id);
        } else {
          contacts[doc.id] = readContact(doc.id, doc.data()!);
        }
      }
      return contacts.values.where((c) => c.phoneNumbers.isNotEmpty).toList();
    });
  }

  @override
  Future<void> upsert(String uid, SpeedDialContact contact) async {
    if (contact.displayName.trim().isEmpty) {
      throw const ValidationException('Contact needs a name');
    }
    if (contact.phoneNumbers.isEmpty) {
      throw const ValidationException('Contact needs at least one number');
    }
    final doc = _collection(uid).doc(contact.id);
    final data = writeContact(contact)
      ..['updatedAt'] = FieldValue.serverTimestamp();
    // Merge writes otherwise leave a removed portrait in the cloud.
    if (contact.customPhoto == null) data['customPhoto'] = FieldValue.delete();
    // `createdAt` only on first write; merge keeps it intact afterwards.
    data.putIfAbsent('createdAt', FieldValue.serverTimestamp);
    await doc.set(data, SetOptions(merge: true));
  }

  @override
  Future<void> delete(String uid, String contactId) =>
      _collection(uid).doc(contactId).delete();
}

class FirestoreOrderingRepository implements OrderingRepository {
  FirestoreOrderingRepository(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('settings')
      .doc('ordering');

  @override
  Stream<List<String>> watchOrder(String uid) {
    return _doc(uid).snapshots().map((snapshot) {
      final order = snapshot.data()?['order'];
      return order is List ? order.whereType<String>().toList() : const [];
    });
  }

  @override
  Future<void> setOrder(String uid, List<String> contactIds) {
    return _doc(
      uid,
    ).set({'order': contactIds, 'updatedAt': FieldValue.serverTimestamp()});
  }
}
