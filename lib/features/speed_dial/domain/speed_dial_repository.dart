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

  /// Increment call counter + stamp last-called. Fire-and-forget safe.
  Future<void> logCall(String uid, String contactId);

  /// Batch-restores entries from a user-supplied backup file. This is the
  /// only multi-contact write and it exclusively accepts previously exported
  /// speed dial entries — never device contacts. [replace] first removes
  /// entries not present in [contacts].
  Future<void> importContacts(
    String uid,
    List<SpeedDialContact> contacts, {
    required bool replace,
  });
}

/// Persistence for the grid order — a single array so any reorder is one
/// write and last-write-wins applies to the whole ordering (the intended
/// semantic).
abstract interface class OrderingRepository {
  Stream<List<String>> watchOrder(String uid);

  Future<void> setOrder(String uid, List<String> contactIds);
}
