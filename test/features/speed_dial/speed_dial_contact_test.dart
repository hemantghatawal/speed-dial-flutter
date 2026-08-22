import 'package:flutter_test/flutter_test.dart';

import 'package:speed_dial/features/speed_dial/domain/contact_label.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

void main() {
  final contact = SpeedDialContact(
    id: 'id-1',
    displayName: 'Amit Sharma',
    nickname: 'Bhai',
    phoneNumbers: const [
      ContactPhone(label: 'mobile', number: '+91 98765', normalized: '+9198765'),
      ContactPhone(label: 'home', number: '011-234', normalized: '011234'),
    ],
    preferredNumber: '011234',
    labels: const {ContactLabel.family, ContactLabel.emergency},
    notes: 'Call on Sundays',
    isFavorite: true,
    callCount: 7,
    lastCalledAt: DateTime(2026, 6, 1),
  );

  test('round-trips through Firestore map', () {
    final restored = SpeedDialContact.fromMap('id-1', contact.toMap());
    expect(restored.displayName, 'Amit Sharma');
    expect(restored.nickname, 'Bhai');
    expect(restored.phoneNumbers, hasLength(2));
    expect(restored.preferredNumber, '011234');
    expect(restored.preferredPhone.label, 'home');
    expect(restored.labels, {ContactLabel.family, ContactLabel.emergency});
    expect(restored.notes, 'Call on Sundays');
    expect(restored.isFavorite, isTrue);
    expect(restored.callCount, 7);
    expect(restored.lastCalledAt, DateTime(2026, 6, 1));
  });

  test('shownName prefers nickname', () {
    expect(contact.shownName, 'Bhai');
    expect(contact.copyWith(nickname: '  ').shownName, 'Amit Sharma');
  });

  test('tolerates unknown labels and malformed phones', () {
    final restored = SpeedDialContact.fromMap('x', {
      'displayName': 'X',
      'phoneNumbers': [
        {'label': 'mobile', 'number': '1', 'normalized': '1'},
        {'label': 'broken'}, // missing number → dropped
        'not-a-map',
      ],
      'labels': ['family', 'no-such-label'],
    });
    expect(restored.phoneNumbers, hasLength(1));
    expect(restored.labels, {ContactLabel.family});
    // Missing preferredNumber falls back to the first phone.
    expect(restored.preferredNumber, '1');
  });

  test('preferredPhone falls back to first when stale', () {
    final stale = contact.copyWith(preferredNumber: 'deleted-number');
    expect(stale.preferredPhone.normalized, '+9198765');
  });
}
