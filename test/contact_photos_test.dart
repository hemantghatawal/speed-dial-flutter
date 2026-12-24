import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:speed_dial/features/contacts/application/contact_photos.dart';
import 'package:speed_dial/features/contacts/domain/device_contact.dart';

void main() {
  final photo = Uint8List.fromList([1, 2, 3]);
  DeviceContact contact(String id, Uint8List? bytes) => DeviceContact(
    id: id,
    displayName: 'Example',
    thumbnail: bytes,
    phones: const [
      DevicePhone(label: 'home', number: '+1 (202) 555-0101'),
      DevicePhone(label: 'work', number: '202-555-0102'),
    ],
  );
  test('both normalized phone numbers match the same local photo', () {
    final index = indexContactPhotos([contact('1', photo)]);
    expect(index['+12025550101'], same(photo));
    expect(index['2025550102'], same(photo));
  });
  test('shared and missing photos fall back to initials', () {
    expect(
      indexContactPhotos([contact('1', photo), contact('2', null)]),
      isEmpty,
    );
    expect(indexContactPhotos([contact('1', Uint8List(0))]), isEmpty);
  });
}
