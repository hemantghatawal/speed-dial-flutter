import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

/// Cloud persistence for speed dial entries.
///
/// Privacy invariant: there is deliberately no bulk-write API. Only a single,
/// user-selected contact can be persisted per call — the device contact list
/// can never be uploaded wholesale.
abstract interface class SpeedDialRepository {
  Stream<List<SpeedDialContact>> watchContacts(String uid);

  Future<void> upsert(String uid, SpeedDialContact contact);

  Future<void> delete(String uid, String contactId);
}

/// Persistence for the grid order — a single array so any reorder is one
/// write and last-write-wins applies to the whole ordering (the intended
/// semantic).
abstract interface class OrderingRepository {
  Stream<List<String>> watchOrder(String uid);

  Future<void> setOrder(String uid, List<String> contactIds);
}
