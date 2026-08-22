# Speed Dial

One tap to reach the people who matter. A Flutter app that keeps your most
important contacts on a customizable grid and syncs them across devices with
Firebase — while your full device contact list never leaves your phone.

Built from the technical blueprint in [PLANNING.md](PLANNING.md).

## What's implemented (Phases 0–6 of the roadmap)

- **Auth:** Google Sign-In (google_sign_in 7 + Firebase Auth), persistent
  session, profile screen, secure sign-out (clears the local Firestore cache).
- **Speed dial core:** device-contact picker with search and permission flow
  (denied / permanently-denied / settings deep link), multi-number selection,
  editor (nickname, labels, notes, favorite, preferred number), Firestore
  persistence with offline support.
- **Home:** greeting, search (name / nickname / number), label + favorites
  filter chips, recent searches, responsive grid (2–4 columns) or list,
  empty/loading/error states, pull-to-refresh, offline banner.
- **Calling:** tap to dial (`tel:`, no CALL_PHONE permission needed),
  long-press menu (Call · Message · WhatsApp · Details · Edit · Favorite ·
  Remove with undo), optional confirm-before-call, call count + last-called
  tracking.
- **Ordering:** drag-and-drop reorder screen; one debounced write per drag
  session to a single ordering document.
- **Customization & sync:** theme (light/dark/system), Material You dynamic
  color or accent color, text size, grid/card customization with live
  preview; preferences dual-written to SharedPreferences (instant boot) and
  Firestore (cross-device merge sync).
- **History:** recent calls + most called, derived from synced call metadata.
- **Security:** optional app lock — 4-digit PIN (salted hash in the system
  keystore via flutter_secure_storage, never synced) with fingerprint/face
  unlock, configurable relock timeout, and automatic wipe on sign-out.
- **Backup & restore:** versioned JSON export via the share sheet, import
  with merge/replace preview; cloud restore is implicit on sign-in.
- **App shortcuts:** long-press the launcher icon for your top 4 contacts.
- Navigation shell (bottom bar / tablet rail), Material 3 theming,
  feature-first architecture with Riverpod 3.

Not yet implemented (later roadmap phases): notifications (birthday /
haven't-called reminders), home-screen widget, Hindi localization.

## Firebase setup (required once)

The repo ships with a placeholder `lib/firebase_options.dart`; until you
replace it the app boots to a setup screen.

1. Create a project at [console.firebase.google.com](https://console.firebase.google.com).
2. **Authentication → Sign-in method → Google → Enable.**
3. **Firestore Database → Create database** (production mode).
4. Deploy the security rules: copy `firebase/firestore.rules` into the Rules
   tab (or `firebase deploy --only firestore:rules` with the Firebase CLI).
5. Install and run the FlutterFire CLI from the repo root:
   ```sh
   dart pub global activate flutterfire_cli
   flutterfire configure        # overwrites lib/firebase_options.dart
   ```
6. Android + Google Sign-In needs your debug signing fingerprint registered:
   ```sh
   cd android && ./gradlew signingReport   # copy the debug SHA-1
   ```
   Add it in Firebase console → Project settings → your Android app →
   *Add fingerprint*, then re-run `flutterfire configure` (or re-download
   `google-services.json`).
7. If Google sign-in fails with "no ID token", pass the project's OAuth
   **web** client ID explicitly:
   ```sh
   flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
   ```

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

- `domain` — pure Dart entities + repository interfaces.
- `data` — Firestore/plugin implementations (the only layer touching SDKs).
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
  contact or entries from a user-supplied backup file.
- **Offline:** Firestore local persistence is the sync engine; all mutations
  queue and replay automatically.
