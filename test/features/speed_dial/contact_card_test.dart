import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:speed_dial/features/contacts/application/contact_photos.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_card.dart';

void main() {
  const person = SpeedDialContact(
    id: 'one',
    displayName: 'Priya',
    preferredNumber: '1234567',
    phoneNumbers: [
      ContactPhone(label: 'Home', number: '1234567', normalized: '1234567'),
    ],
  );
  for (final columns in [1, 2, 3]) {
    testWidgets('Initials and labels stay separate in $columns columns', (
      tester,
    ) async {
      final prefs = UserPreferences(columns: columns, showNumbers: true);
      final width =
          (320 - 32 - (columns - 1) * ContactCard.spacing(prefs)) / columns;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [contactPhotosProvider.overrideWithValue({})],
          child: MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
              child: Center(
                child: SizedBox(
                  width: width,
                  height: width / ContactCard.aspectRatio(prefs),
                  child: ContactCard(
                    contact: const SpeedDialContact(
                      id: 'test',
                      displayName: 'Priya Krishnamurthy',
                      preferredNumber: '1234567',
                      phoneNumbers: [
                        ContactPhone(
                          label: 'Home',
                          number: '1234567',
                          normalized: '1234567',
                        ),
                      ],
                    ),
                    prefs: prefs,
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final name = tester.getRect(find.text('Priya Krishnamurthy'));
      expect(
        tester.getRect(find.text('PK')).bottom,
        lessThanOrEqualTo(name.top),
      );
      expect(
        name.bottom,
        lessThanOrEqualTo(tester.getRect(find.text('1234567')).top + 0.01),
      );
      expect(tester.takeException(), isNull);
    });
    testWidgets(
      'Photo fills a $columns-column tile and the whole tile is tappable',
      (tester) async {
        final bytes = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAC0lEQVQYV2NgAAIAAAUAAYoz1eIAAAAASUVORK5CYII=',
        );
        final prefs = UserPreferences(columns: columns);
        final width =
            (360 - 32 - (columns - 1) * ContactCard.spacing(prefs)) / columns;
        var taps = 0;
        var holds = 0;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              contactPhotosProvider.overrideWithValue({'1234567': bytes}),
            ],
            child: MaterialApp(
              home: Center(
                child: SizedBox.square(
                  dimension: width,
                  child: ContactCard(
                    contact: person,
                    prefs: prefs,
                    onTap: () => taps++,
                    onLongPress: () => holds++,
                  ),
                ),
              ),
            ),
          ),
        );
        final tile = tester.getRect(find.byType(ContactCard));
        final name = tester.getRect(find.text('Priya'));
        expect(tester.getRect(find.byType(Image)), tile);
        expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.cover);
        expect(tile.right - name.right, inInclusiveRange(6, 12));
        expect(tile.bottom - name.bottom, inInclusiveRange(5, 10));
        await tester.tapAt(name.center);
        await tester.longPressAt(tile.center);
        expect(taps, 1);
        expect(holds, 1);
      },
    );
  }
}
