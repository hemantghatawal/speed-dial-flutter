import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/services/phone_number_service.dart';
import 'package:speed_dial/features/contacts/application/contact_picker_providers.dart';
import 'package:speed_dial/features/contacts/domain/device_contact.dart';

// Build once per address book change. Only selected photos are included in a manual backup.
final contactPhotosProvider = Provider<Map<String, Uint8List>>((ref) {
  return indexContactPhotos(
    ref.watch(deviceContactsProvider).value ?? const [],
  );
});

Map<String, Uint8List> indexContactPhotos(List<DeviceContact> contacts) {
  const phones = PhoneNumberService();
  final byNumber = <String, Uint8List>{};
  final owners = <String, String>{};
  for (final contact in contacts) {
    for (final phone in contact.phones) {
      final key = phones.normalize(phone.number);
      if (key.isEmpty) continue;
      final owner = owners.putIfAbsent(key, () => contact.id);
      if (owner != contact.id) {
        // A shared number cannot reliably identify the right portrait.
        owners[key] = '';
        byNumber.remove(key);
      } else if (contact.thumbnail?.isNotEmpty == true) {
        byNumber[key] = contact.thumbnail!;
      }
    }
  }
  return byNumber;
}
