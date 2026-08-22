import 'package:flutter_test/flutter_test.dart';

import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

SpeedDialContact contact(String id, {DateTime? createdAt}) => SpeedDialContact(
      id: id,
      displayName: 'Contact $id',
      phoneNumbers: const [
        ContactPhone(label: 'mobile', number: '123', normalized: '123'),
      ],
      preferredNumber: '123',
      createdAt: createdAt,
    );

void main() {
  group('reconcileOrder', () {
    test('follows the ordering array', () {
      final result = reconcileOrder(
        [contact('a'), contact('b'), contact('c')],
        ['c', 'a', 'b'],
      );
      expect(result.map((c) => c.id), ['c', 'a', 'b']);
    });

    test('ignores stale ids for deleted contacts', () {
      final result = reconcileOrder(
        [contact('a')],
        ['ghost', 'a', 'gone'],
      );
      expect(result.map((c) => c.id), ['a']);
    });

    test('appends contacts missing from the order, oldest first', () {
      final result = reconcileOrder(
        [
          contact('a'),
          contact('new2', createdAt: DateTime(2026, 2)),
          contact('new1', createdAt: DateTime(2026, 1)),
        ],
        ['a'],
      );
      expect(result.map((c) => c.id), ['a', 'new1', 'new2']);
    });

    test('empty order keeps all contacts', () {
      final result = reconcileOrder([contact('a'), contact('b')], []);
      expect(result, hasLength(2));
    });
  });
}
