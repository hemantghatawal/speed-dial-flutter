import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:speed_dial/core/config/firebase_status.dart';
import 'package:speed_dial/core/storage/shared_preferences_provider.dart';
import 'package:speed_dial/firebase_options.dart';

export 'package:speed_dial/app/app.dart' show SpeedDialApp;

/// Initializes everything the widget tree needs before the first frame:
/// Firebase (only when configured) and the local preferences cache, which is
/// loaded up front so theme/layout render without a flash of defaults.
Future<List<Override>> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final options = DefaultFirebaseOptions.currentPlatform;
  final configured = options.apiKey != 'REPLACE_ME';
  final preferences = SharedPreferences.getInstance();
  if (configured) {
    await Firebase.initializeApp(options: options);
  }

  final sharedPreferences = await preferences;
  return [
    firebaseReadyProvider.overrideWithValue(configured),
    sharedPreferencesProvider.overrideWithValue(sharedPreferences),
  ];
}
