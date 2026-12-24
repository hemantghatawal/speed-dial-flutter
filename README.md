# Speed Dial

One tap to reach the people who matter. A Flutter app that keeps your most
important contacts on a customizable grid and syncs them across devices with
Firebase — while your full device contact list never leaves your phone.

## First release

Keep the existing Flutter, Riverpod, GoRouter and Firebase stack. Prioritize a
physical Android device test covering Google sign-in, contact selection,
direct calling and the dialer fallback, restart and offline edits followed by sync. Configure
release signing before distribution. Defer new features until these checks pass.

## What's implemented (Phases 0–6 of the roadmap)

- **Auth:** Google Sign-In (google_sign_in 7 + Firebase Auth), persistent
  session, profile screen, secure sign-out (clears the local Firestore cache).
- **Speed dial core:** device-contact picker with search and permission flow
  (denied / permanently-denied / settings deep link), multi-number selection,
  editor (nickname, notes, favorite, preferred number), Firestore
  persistence with offline support.
- **Home:** contact photos, responsive grid with one to three cards per row,
  empty/loading/error states, pull-to-refresh, offline banner.
- **Calling:** one-tap Android calling with CALL_PHONE permission, dialer fallback when denied,
  long-press menu (Call · Message · WhatsApp · Details · Edit · Favorite ·
  Remove with undo).
- **Ordering:** Hold a tile and drag it onto another to move it. Release without
  moving for contact options. Each completed move saves the new order once.
- **Customization & sync:** theme (light/dark/system), Material You dynamic
  color or accent color, grid/card customization with live
  preview; preferences dual-written to SharedPreferences (instant boot) and
  Firestore (cross-device merge sync).
- **Backup & restore:** Settings → Backup & restore saves one manual Firestore
  snapshot per account. It includes only Speed Dial entries, available photo
  thumbnails, grid order and preferences. The snapshot under
  `users/{uid}/backup` is separate from live sync. Restore replaces the synced
  grid and settings after confirmation and leaves the phone address book intact.
- **App shortcuts:** long-press the launcher icon for your top 4 contacts.
- Settings includes Appearance directly below Backup & restore. Fewer
  cards per row give each contact more room. Text follows the system size.

## Android builds

Install Flutter and the Android SDK, then run `flutter doctor -v` and
`flutter doctor --android-licenses`. Use `flutter build apk --debug` for
local testing. A debug build works without an upload key.

For Play distribution, keep the upload keystore outside the repository.
Copy `android/key.properties.example` to the ignored `android/key.properties`
and fill it in locally. Use an absolute keystore path. Run
`flutter build appbundle --release` and test through Play internal testing.
Register the Play app signing certificate SHA-1 in Firebase for Google sign-in
on Play builds. Use the debug certificate for local debug builds.

## Firebase for Android

The Android app `com.hemantghatawal.speeddial` uses Firebase project
`speed-dial-33dc4`. Only Android is configured. The Firebase console should
have Google authentication enabled and a default Firestore database.

For a new development machine, run `cd android && ./gradlew signingReport`
after the first Flutter build. Register the debug SHA-1 and SHA-256 in
Firebase project settings. Refresh configuration from the project root.

```sh
dart pub global activate flutterfire_cli
dart pub global run flutterfire_cli:flutterfire configure --project=speed-dial-33dc4 --platforms=android --android-package-name=com.hemantghatawal.speeddial
```

Validate rules with `firebase deploy --only firestore:rules --project speed-dial-33dc4 --dry-run`.
Publishing replaces the active rules, so review access changes first.

## Run

```sh
flutter pub get
flutter run
```

Tests and analysis:

```sh
flutter analyze
flutter test
```

## Architecture

Feature-first modules under `lib/features/<feature>/{domain,data,application,presentation}`:

- `domain` — models, business rules and repository interfaces. Keep widget styling in presentation.
- `data` — Firestore and device service implementations.
- `application` — Riverpod providers/notifiers (state, orchestration).
- `presentation` — screens and widgets.

Key design decisions (rationale in [PLANNING.md](PLANNING.md)):

- **Ordering** lives in one array document (`settings/ordering`) so any
  reorder costs exactly one write and last-write-wins is the intended
  conflict semantic; `reconcileOrder` tolerates drift against the contact set.
- **Preferences** are merge-written at field granularity, so two devices
  changing different settings both win.
- **Privacy invariant:** the repository layer has no path that uploads the
  device contact list — writes accept either a single explicitly selected
  contact or entries from the signed-in user’s Speed Dial backup.
- **Offline:** Firestore local persistence is the sync engine; all mutations
  queue and replay automatically.
