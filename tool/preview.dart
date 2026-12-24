// Emulator-only entry point. Never connects to Firebase or places calls.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:speed_dial/app/app.dart';
import 'package:speed_dial/features/sync/application/connectivity_provider.dart';
import 'package:speed_dial/core/config/firebase_status.dart';
import 'package:speed_dial/core/services/phone_number_service.dart';
import 'package:speed_dial/core/storage/shared_preferences_provider.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/auth/domain/app_user.dart';
import 'package:speed_dial/features/calling/application/call_controller.dart';
import 'package:speed_dial/features/calling/data/call_launcher_service.dart';
import 'package:speed_dial/features/contacts/application/contact_picker_providers.dart';
import 'package:speed_dial/features/contacts/domain/device_contact.dart';
import 'package:speed_dial/features/settings/application/preferences_providers.dart';
import 'package:speed_dial/features/settings/data/preferences_repository.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/contact_label.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/widgets_platform/application/quick_actions_service.dart';

class _PreviewLauncher extends CallLauncherService {
  const _PreviewLauncher() : super(const PhoneNumberService());
  @override
  Future<void> call(String number) async {}
  @override
  Future<void> sms(String number) async {}
  @override
  Future<void> whatsapp(String number) async {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setPrefix('preview.');
  final prefs = await SharedPreferences.getInstance();
  final file = File(
    '/data/user/0/com.hemantghatawal.speeddial/files/portraits.png',
  );
  final image = await file.exists()
      ? await decodeImageFromList(await file.readAsBytes())
      : null;
  const names = [
    'Maa',
    'Papa',
    'Ananya',
    'Aarav',
    'Riya',
    'Kabir',
    'Meera',
    'Rohan',
    'Nani',
    'Office',
    'Neha',
    'Vikram',
  ];
  final contacts = <SpeedDialContact>[];
  final devices = <DeviceContact>[];
  for (var i = 0; i < names.length; i++) {
    final number = '+120255501${i.toString().padLeft(2, '0')}';
    contacts.add(
      SpeedDialContact(
        id: '$i',
        displayName: names[i],
        preferredNumber: number,
        phoneNumbers: [
          ContactPhone(label: 'Mobile', number: number, normalized: number),
        ],
        labels: {
          i < 3 || i == 8
              ? ContactLabel.family
              : i >= 9
              ? ContactLabel.work
              : ContactLabel.friends,
        },
        isFavorite: i < 2 || i == 4,
      ),
    );
    if (image != null && i < 9) {
      final recorder = ui.PictureRecorder();
      final size = image.width / 3;
      Canvas(recorder).drawImageRect(
        image,
        Rect.fromLTWH(i % 3 * size, i ~/ 3 * size, size, size),
        const Rect.fromLTWH(0, 0, 240, 240),
        Paint()..filterQuality = FilterQuality.medium,
      );
      final picture = recorder.endRecording();
      final portrait = await picture.toImage(240, 240);
      final bytes = await portrait.toByteData(format: ui.ImageByteFormat.png);
      devices.add(
        DeviceContact(
          id: '$i',
          displayName: names[i],
          phones: [DevicePhone(label: 'Mobile', number: number)],
          thumbnail: bytes!.buffer.asUint8List(),
        ),
      );
      portrait.dispose();
      picture.dispose();
    }
  }
  image?.dispose();
  runApp(
    ProviderScope(
      overrides: [
        firebaseReadyProvider.overrideWithValue(true),
        sharedPreferencesProvider.overrideWithValue(prefs),
        authStateProvider.overrideWith(
          (_) => Stream.value(
            const AppUser(
              uid: 'preview',
              displayName: 'Demo',
              email: 'demo@example.com',
            ),
          ),
        ),
        currentUidProvider.overrideWithValue(null),
        preferencesRepositoryProvider.overrideWithValue(
          PreferencesRepository(prefs, null),
        ),
        speedDialContactsProvider.overrideWith((_) => Stream.value(contacts)),
        contactOrderProvider.overrideWith(
          (_) => Stream.value(contacts.map((c) => c.id).toList()),
        ),
        isOfflineProvider.overrideWith((_) => Stream.value(false)),
        deviceContactsProvider.overrideWith((_) async => devices),
        callLauncherProvider.overrideWithValue(const _PreviewLauncher()),
        quickActionsSyncProvider.overrideWith((_) {}),
      ],
      child: const SpeedDialApp(),
    ),
  );
}
