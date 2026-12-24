import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:image/image.dart' as img;
import 'package:speed_dial/features/speed_dial/presentation/contact_editor_screen.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_card.dart';
import 'package:speed_dial/features/speed_dial/data/firestore_speed_dial_repository.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:speed_dial/app/app.dart';
import 'package:speed_dial/core/config/firebase_status.dart';
import 'package:speed_dial/core/storage/shared_preferences_provider.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/auth/domain/app_user.dart';
import 'package:speed_dial/features/contacts/application/contact_picker_providers.dart';
import 'package:speed_dial/features/settings/application/preferences_providers.dart';
import 'package:speed_dial/features/settings/data/preferences_repository.dart';
import 'package:speed_dial/features/sync/application/connectivity_provider.dart';
import 'package:speed_dial/features/widgets_platform/application/quick_actions_service.dart';

Future<void> startApp(WidgetTester tester, {FakeFirebaseFirestore? db}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        firebaseReadyProvider.overrideWithValue(true),
        sharedPreferencesProvider.overrideWithValue(prefs),
        authStateProvider.overrideWith(
          (_) => Stream.value(
            const AppUser(
              uid: 'test',
              displayName: 'Test',
              email: 'test@example.com',
            ),
          ),
        ),
        currentUidProvider.overrideWithValue(db == null ? null : 'test'),
        if (db != null) firestoreProvider.overrideWithValue(db),
        if (db != null)
          contactPhotoPickerProvider.overrideWithValue(
            () async => img.encodePng(img.Image(width: 24, height: 24)),
          ),
        preferencesRepositoryProvider.overrideWithValue(
          PreferencesRepository(prefs, null),
        ),
        deviceContactsProvider.overrideWith((_) async => const []),
        quickActionsSyncProvider.overrideWith((_) {}),
        isOfflineProvider.overrideWith((_) => Stream.value(false)),
      ],
      child: const SpeedDialApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Edit supports photo changes, removal and undo', (tester) async {
    final db = FakeFirebaseFirestore();
    final repo = FirestoreSpeedDialRepository(db);
    await repo.upsert(
      'test',
      const SpeedDialContact(
        id: 'sam',
        displayName: 'Sam',
        preferredNumber: '123',
        phoneNumbers: [
          ContactPhone(number: '123', normalized: '123', label: 'mobile'),
        ],
      ),
    );
    await startApp(tester, db: db);
    await tester.longPress(find.byType(ContactCard));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ContactCard));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add photo'));
    await tester.pumpAndSettle();
    expect(find.text('Remove photo'), findsOneWidget);
    expect((await repo.watchContacts('test').first).single.customPhoto, isNull);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      (await repo.watchContacts('test').first).single.customPhoto,
      isNotEmpty,
    );
    expect(
      find.descendant(
        of: find.byType(ContactCard),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byType(ContactCard));
    await tester.pumpAndSettle();
    expect(find.text('Change photo'), findsOneWidget);
    for (final label in [
      'Remove from Speed Dial',
      'Cancel',
      'Remove from Speed Dial',
      'Remove',
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(find.byType(ContactCard), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(
      (await repo.watchContacts('test').first).single.customPhoto,
      isNotEmpty,
    );
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
  });
  testWidgets(
    'Settings includes appearance below backup with a responsive grid',
    (tester) async {
      await startApp(tester);
      expect(find.text('Speed Dial'), findsOneWidget);
      expect(find.byType(SearchBar), findsNothing);
      expect(find.byType(FilterChip), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byTooltip('Appearance'), findsNothing);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Backup & restore'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Appearance')).dy,
        greaterThan(tester.getTopLeft(find.text('Backup & restore')).dy),
      );
      expect(find.text('Cards per row'), findsOneWidget);
      for (final n in [1, 2, 3]) {
        await tester.tap(find.text('$n'));
        await tester.pumpAndSettle();
        final grid = tester.widget<GridView>(find.byType(GridView));
        expect(
          (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
              .crossAxisCount,
          n,
        );
      }
      for (final item in [
        'Security',
        'Permissions',
        'History',
        'Feedback',
        'Calling',
        'Reorder contacts',
        'Layout',
        'Text size',
        'Initials size',
      ]) {
        expect(find.text(item), findsNothing);
      }
    },
  );
}
