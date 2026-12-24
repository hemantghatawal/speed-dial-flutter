import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speed_dial/features/contacts/application/contact_picker_providers.dart';
import 'package:speed_dial/features/contacts/data/device_contacts_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speed_dial/features/contacts/application/contact_photos.dart';
import 'package:speed_dial/features/contacts/domain/device_contact.dart';

class _CountingRepository extends DeviceContactsRepository {
  final requests = <String>[];
  @override
  Future<Uint8List?> thumbnail(String id) async {
    requests.add(id);
    return Uint8List.fromList([1]);
  }
}

void main() {
  test(
    'only requested portraits load and two numbers share a thumbnail',
    () async {
      final contacts = [
        for (var i = 0; i < 10000; i++)
          DeviceContact(
            id: 'id$i',
            displayName: 'Name',
            phones: [
              DevicePhone(label: 'home', number: '1234$i'),
              DevicePhone(label: 'work', number: '5678$i'),
            ],
          ),
      ];
      final repo = _CountingRepository();
      final container = ProviderContainer(
        overrides: [
          deviceContactsRepositoryProvider.overrideWithValue(repo),
          numberOwnersProvider.overrideWith(
            (_) async => uniqueOwners(contacts),
          ),
        ],
      );
      addTearDown(container.dispose);
      await container.read(numberOwnersProvider.future);
      for (final number in ['123442', '567842', '000']) {
        container.listen(
          contactPhotosProvider(number),
          (_, _) {},
          fireImmediately: true,
        );
      }
      await container.pump();
      expect(repo.requests, ['id42']);
      expect(
        container.read(contactPhotosProvider('123442')),
        same(container.read(contactPhotosProvider('567842'))),
      );
      expect(container.read(contactPhotosProvider('123442')), isNotNull);
      expect(container.read(contactPhotosProvider('000')), isNull);
    },
  );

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
