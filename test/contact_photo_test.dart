import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:speed_dial/features/speed_dial/data/contact_photo_picker.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_editor_screen.dart';

void main() {
  test('portraits are cropped and bounded', () {
    final result = img.decodeJpg(
      preparePortrait(img.encodePng(img.Image(width: 700, height: 600))),
    )!;
    expect([result.width, result.height], [512, 512]);
  });
  testWidgets('preview, cancel replacement and remove custom photo', (
    tester,
  ) async {
    final photo = img.encodePng(img.Image(width: 12, height: 12));
    var picks = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contactPhotoPickerProvider.overrideWithValue(
            () async => picks++ == 0 ? photo : null,
          ),
        ],
        child: MaterialApp(
          home: ContactEditorScreen(
            draft: SpeedDialContact(
              id: '',
              displayName: 'Sam',
              preferredNumber: '123',
              phoneNumbers: [
                ContactPhone(number: '123', normalized: '123', label: 'mobile'),
              ],
            ),
          ),
        ),
      ),
    );
    for (final label in ['Add photo', 'Change photo', 'Remove photo']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(find.text('Add photo'), findsOneWidget);
  });
}
