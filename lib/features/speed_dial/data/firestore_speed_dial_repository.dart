import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_repository.dart';

SpeedDialContact readContact(String id, Map<String, dynamic> data) {
  final contact = SpeedDialContact.fromMap(id, data);
  final photo = data['photo'];
  return photo is Blob ? contact.copyWith(restoredPhoto: photo.bytes) : contact;
}

Map<String, dynamic> writeContact(SpeedDialContact contact) => {
  ...contact.toMap(),
  if (contact.restoredPhoto case final bytes?) 'photo': Blob(bytes),
  if (contact.createdAt case final created?) 'createdAt': created,
};

class FirestoreSpeedDialRepository implements SpeedDialRepository {
  FirestoreSpeedDialRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _firestore.collection('users').doc(uid).collection('speedDial');

  @override
  Stream<List<SpeedDialContact>> watchContacts(String uid) {
    return _collection(uid).snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => readContact(doc.id, doc.data()))
          .where((c) => c.phoneNumbers.isNotEmpty)
          .toList(),
    );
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
    // `createdAt` only on first write; merge keeps it intact afterwards.
    data.putIfAbsent('createdAt', FieldValue.serverTimestamp);
    await doc.set(data, SetOptions(merge: true));
  }

  @override
  Future<void> delete(String uid, String contactId) =>
      _collection(uid).doc(contactId).delete();

  @override
  Future<void> importContacts(
    String uid,
    List<SpeedDialContact> contacts, {
    required bool replace,
  }) async {
    final collection = _collection(uid);
    final batch = _firestore.batch();
    if (replace) {
      final existing = await collection.get();
      final keep = contacts.map((c) => c.id).toSet();
      for (final doc in existing.docs) {
        if (!keep.contains(doc.id)) batch.delete(doc.reference);
      }
    }
    for (final contact in contacts) {
      batch.set(
        collection.doc(contact.id),
        contact.toMap()..['updatedAt'] = FieldValue.serverTimestamp(),
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }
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
