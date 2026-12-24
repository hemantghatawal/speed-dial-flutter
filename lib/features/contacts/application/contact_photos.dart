import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/services/phone_number_service.dart';
import 'package:speed_dial/features/contacts/application/contact_picker_providers.dart';
import 'package:speed_dial/features/contacts/domain/device_contact.dart';
import 'package:speed_dial/features/permissions/application/permission_providers.dart';

// Home needs neither a sorted picker list nor every address-book photo.
final numberOwnersProvider = FutureProvider<Map<String, String>>((ref) async {
  final repository = ref.watch(deviceContactsRepositoryProvider);
  if (await ref.watch(contactsPermissionProvider.future) !=
      ContactsPermission.granted) {
    return {};
  }
  final contacts = await repository.getNumbers();
  return uniqueOwners(contacts);
});

Map<String, String> uniqueOwners(List<DeviceContact> contacts) {
  const phones = PhoneNumberService();
  final owners = <String, String>{};
  for (final contact in contacts) {
    for (final phone in contact.phones) {
      final key = phones.normalize(phone.number);
      if (key.isEmpty) continue;
      if (owners.putIfAbsent(key, () => contact.id) != contact.id) {
        owners[key] = '';
      }
    }
  }
  owners.removeWhere((_, id) => id.isEmpty);
  return owners;
}

final thumbnailProvider = FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, id) {
    if (ref.watch(numberOwnersProvider).asData == null) return null;
    // Keep visited tiles warm across scrolls until the address book refreshes.
    ref.keepAlive();
    return ref.watch(deviceContactsRepositoryProvider).thumbnail(id);
  },
);

final contactPhotosProvider = Provider.autoDispose.family<Uint8List?, String>((
  ref,
  number,
) {
  final id = ref.watch(numberOwnersProvider).value?[number];
  return id == null ? null : ref.watch(thumbnailProvider(id)).value;
});

Map<String, Uint8List> indexContactPhotos(List<DeviceContact> contacts) {
  final owners = uniqueOwners(contacts);
  final photos = {
    for (final c in contacts)
      if (c.thumbnail?.isNotEmpty == true) c.id: c.thumbnail!,
  };
  return {for (final entry in owners.entries) entry.key: ?photos[entry.value]};
}
