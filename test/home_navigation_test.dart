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

void main() {
  testWidgets('Speed Dial opens appearance and settings directly', (
    tester,
  ) async {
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
          currentUidProvider.overrideWithValue(null),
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
    expect(find.text('Speed Dial'), findsOneWidget);
    expect(find.byType(SearchBar), findsNothing);
    expect(find.byType(FilterChip), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.byTooltip('Appearance'));
    await tester.pumpAndSettle();
    expect(find.text('Theme'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Backup & restore'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNothing);
    for (final item in [
      'Security',
      'Permissions',
      'History',
      'Feedback',
      'Calling',
      'Appearance',
    ]) {
      expect(find.text(item), findsNothing);
    }
  });
}
