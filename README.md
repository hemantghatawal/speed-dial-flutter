<p align="center"><img src="assets/brand/logo.png" width="88" alt=""></p>

# Speed Dial

Tap a photo to call someone. Speed Dial turns the contacts you choose into a customisable Android calling grid. Drag cards into place, choose a photo for each person and keep the layout in sync across devices.

**[Download the Android preview APK](https://github.com/hemantghatawal/speed-dial-flutter/releases/download/v1.0.0-preview.1/speed-dial-preview.apk)** · [Release notes and checksum](https://github.com/hemantghatawal/speed-dial-flutter/releases/tag/v1.0.0-preview.1) · [Report an issue](https://github.com/hemantghatawal/speed-dial-flutter/issues)

## Install and make your first call

The preview requires Android 7.0 or later and a Google account. This is an optimised build signed with a development certificate. A future production build with a different signing key will require a fresh installation.

1. Download the APK on your Android phone and open it. If Android prompts you, allow installation from the app you used to open the file.
2. Sign in with Google. Tap **+** and allow contact access to choose a person and number.
3. Choose a photo if you like, then tap **Save**.
4. Tap the card to call. With phone permission, a tap can start a call immediately. Without it, Speed Dial opens the system dialler.

## Customise the grid

| Action | How |
| --- | --- |
| Reorder contacts | Hold a card and drag it onto another card. |
| Change a photo | Tap **Edit**, select a card, change the photo and save. Tap **Done** to return to calling. |
| Remove a card | Select **Edit → a card → Remove from Speed Dial**. Confirm removal or use **Undo** to bring it back. |
| Adjust the layout | Open **Settings → Appearance** to preview one, two or three cards per row and adjust the theme and labels. |
| Back up or restore | Open **Settings → Backup & restore**. Restoring replaces your synced grid and preferences after confirmation. |

## Privacy and sync

- Speed Dial reads your address book locally. Editing or removing a card leaves the original phone contact unchanged.
- Google sign-in identifies your account. Cloud Firestore syncs the contacts you add, including their phone numbers, custom photos, order and preferences. The full address book stays on the device.
- A manual backup stores one separate snapshot per account, including available thumbnails for selected contacts. A new backup replaces the previous snapshot.

## Run from source

Use Flutter with Dart 3.11.5 or later in the 3.x series, Android Studio’s bundled JDK (Java 21 or newer), the Android SDK and an Android device or emulator. Firebase is configured for Android only.

```sh
git clone https://github.com/hemantghatawal/speed-dial-flutter.git
cd speed-dial-flutter
flutter doctor -v
flutter pub get
```

Firebase client files are generated locally and ignored by Git. Before running tests or building, register `com.hemantghatawal.speeddial` in your Firebase project. Enable Google sign-in, add your debug certificate's SHA-1 and SHA-256 fingerprints, and create a Firestore database. Download your Android configuration to `android/app/google-services.json`. Install the Firebase CLI and sign in. FlutterFire generates `lib/firebase_options.dart` in the steps below. Review the [Firestore rules](firebase/firestore.rules) and deploy them to your own project.

```sh
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=YOUR_PROJECT_ID --platforms=android --android-package-name=com.hemantghatawal.speeddial
firebase deploy --only firestore:rules --project YOUR_PROJECT_ID
flutter run
```

To check the signing fingerprints, use **Gradle → app → Tasks → android → signingReport** in Android Studio. If you add a fingerprint after setup, download an updated Android configuration and rerun FlutterFire. Keep signing keys and service account credentials out of Git.

## Test and build

```sh
flutter analyze
flutter test
flutter build apk --debug
```

The debug APK is written to `build/app/outputs/flutter-apk/app-debug.apk`. For a production build, copy [key.properties.example](android/key.properties.example) to `android/key.properties`, configure your private keystore outside the repository and register the signing certificate with Firebase. Run `flutter build apk --release` for an APK or `flutter build appbundle --release` for Google Play.

## Project structure

Flutter renders the interface, Riverpod manages state and GoRouter handles navigation. Each [feature](lib/features) separates presentation, application logic, domain models and data access.

- [Speed dial](lib/features/speed_dial) manages contact cards, ordering and photo editing.
- [Calling](lib/features/calling) handles direct calls and the dialler fallback.
- [Contacts](lib/features/contacts) reads device contacts and loads grid photos on demand.
- [Backup](lib/features/backup) captures and restores manual snapshots.
- [Tests](test) cover contact matching, grid gestures, photo editing, backups and navigation.
