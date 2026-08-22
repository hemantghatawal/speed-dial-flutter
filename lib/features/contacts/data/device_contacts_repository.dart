import 'package:flutter_contacts/flutter_contacts.dart';

import 'package:speed_dial/features/contacts/domain/device_contact.dart';

/// Reads device contacts via flutter_contacts. Read-only by design — this
/// app never writes to the device address book, and this data never leaves
/// the device.
class DeviceContactsRepository {
  const DeviceContactsRepository();

  Future<List<DeviceContact>> getContacts() async {
    final contacts = await FlutterContacts.getAll(
      properties: {
        ContactProperty.name,
        ContactProperty.phone,
        ContactProperty.photoThumbnail,
      },
    );
    return contacts
        .where((c) => c.phones.isNotEmpty && c.id != null)
        .map(
          (c) => DeviceContact(
            id: c.id!,
            displayName: (c.displayName?.isNotEmpty ?? false)
                ? c.displayName!
                : 'Unnamed',
            phones: c.phones
                .map((p) => DevicePhone(label: _labelOf(p), number: p.number))
                .toList(),
            thumbnail: c.photo?.thumbnail,
          ),
        )
        .toList()
      ..sort((a, b) =>
          a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
  }

  String _labelOf(Phone phone) {
    if (phone.label.label == PhoneLabel.custom) {
      final custom = phone.label.customLabel;
      return (custom == null || custom.isEmpty) ? 'other' : custom;
    }
    return phone.label.label.name;
  }
}
