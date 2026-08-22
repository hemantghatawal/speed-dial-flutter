import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:speed_dial/app/app.dart';
import 'package:speed_dial/core/storage/shared_preferences_provider.dart';

void main() {
  testWidgets('boots to the Firebase setup screen when unconfigured',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SpeedDialApp(),
      ),
    );
    await tester.pumpAndSettle();

    // The placeholder firebase_options.dart is unconfigured, so the router
    // must land on the setup screen instead of touching Firebase.
    expect(find.text('Firebase setup required'), findsOneWidget);
  });
}
