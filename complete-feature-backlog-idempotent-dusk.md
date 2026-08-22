# Speed Dial — Project Roadmap & Milestone 1 Plan

## Context

The user wants to build a production-quality **Speed Dial** Flutter app, but the explicit priority is **learning Flutter deeply, not shipping fast**. The full feature backlog (auth, contacts, calling, Firestore sync, grid customization, offline support, etc.) is the long-term roadmap — it must NOT be built at once. Work proceeds in the smallest possible milestones, each one a lesson.

**Calibration (from user answers):**
- Target device: **Android emulator** (Android Studio is installed)
- Experience: **complete Flutter/Dart beginner**, but knows **React** — use React comparisons throughout
- Milestone 1: **Setup + Hello Flutter** (project creation, file-by-file walkthrough, run on emulator)
- Teaching mode: **Mixed** — Claude writes boilerplate/plumbing; the user writes the interesting parts as exercises

**Environment (verified):**
- Directory `/Users/kanishkkaushik/Documents/speed-dial` is **empty** — greenfield project
- Flutter SDK at `/Users/kanishkkaushik/Documents/flutter/bin/flutter` (works; an upgrade is available but not required)
- Android Studio + Xcode installed; not yet verified: Android toolchain, emulator (AVD), licenses — `flutter doctor` will tell us

## Teaching conventions (apply to every milestone)

1. Explain each Flutter/Dart concept **before** the code that uses it, with a React analogy where useful.
2. Explain **why** a package is needed before adding it to `pubspec.yaml`.
3. Explain every new folder/file when it's created.
4. Mixed hands-on: Claude scaffolds boilerplate; the user writes the core widget/logic parts as a small exercise; Claude reviews their code and gives feedback.
5. End each milestone with: a short exercise + 2–3 comprehension-check questions. Don't start the next milestone until the user confirms understanding.
6. One milestone per session-ish chunk; never bundle multiple backlog features.

## Long-term roadmap (order of milestones — NOT built now)

Phased so each milestone teaches one new concept and builds on the last:

- **Phase 0 — Foundations**: M1 Setup + Hello Flutter → M2 Dart essentials via small edits → M3 Layout basics (Row/Column/Container) → M4 Static Speed Dial card widget → M5 Static grid of hardcoded contacts (GridView)
- **Phase 1 — Interactivity & state**: StatefulWidget + setState → search bar filtering hardcoded list → navigation (add/edit screens with forms) → state management (Provider or Riverpod, introduced when setState hurts)
- **Phase 2 — Device integration**: permissions (permission_handler) → read device contacts → tap-to-call (url_launcher) → long-press menu (SMS/WhatsApp)
- **Phase 3 — Persistence**: SharedPreferences (grid column setting — the core grid-customization feature lands here) → local database (Hive) for speed-dial contacts
- **Phase 4 — Firebase**: Google Sign-In + Firebase Auth → Firestore sync (only selected contacts, never full contact list) → offline queue → backup/restore
- **Phase 5 — Polish**: settings screen (theme, accent, font size) → card customization → animations/Hero → usage stats → notifications → i18n (English/Hindi) + accessibility
- **Phase 6 — Android extras & release**: home-screen widget, app shortcuts, Material You, security (PIN/biometric), testing (unit/widget/integration), APK build, Play Store prep

The backlog file itself should be saved into the repo (see M1 step 6) so the roadmap lives with the code.

## Milestone 1 — Setup + Hello Flutter (the only thing to implement now)

Goal: a running Flutter app on the Android emulator, with the user understanding every file in the project and the basic widget model.

### Steps

1. **Environment check** — run `flutter doctor -v`; fix whatever it flags for Android (SDK licenses via `flutter doctor --android-licenses`, create an AVD via Android Studio if none exists — check with `emulator -list-avds` / `flutter emulators`). Explain what each toolchain piece does.
2. **Lesson: what Flutter is** — brief explanation before any code: widget tree ≈ React component tree, `build()` ≈ render, everything-is-a-widget, hot reload ≈ fast refresh, Dart's role.
3. **Create the project** — `flutter create` in `/Users/kanishkkaushik/Documents/speed-dial` (org e.g. `com.kanishk.speeddial`, project name `speed_dial` — Dart requires snake_case). Platforms: android + ios only (skip web/desktop noise).
4. **Walkthrough of generated structure** — explain each item: `pubspec.yaml` (≈ package.json), `lib/main.dart` (entry point), `android/` & `ios/` host projects, `analysis_options.yaml` (≈ ESLint config), `test/`, what `.dart_tool/` and lockfile are. Keep it tour-level, not exhaustive.
5. **Read `main.dart` line by line** — `main()`, `runApp`, `MaterialApp`, `Scaffold`, `StatelessWidget` vs `StatefulWidget`, `setState` (≈ useState), `BuildContext`. The default counter app is the teaching vehicle — don't replace it yet.
6. **Housekeeping** — `git init` + first commit; save the feature backlog as `BACKLOG.md` in the repo; create a short `CLAUDE.md` recording the teaching conventions and roadmap phase we're in.
7. **Run it** — launch emulator, `flutter run`, demonstrate hot reload by changing the theme color / app bar title live.
8. **Exercise for the user** (mixed mode — they write this part):
   - Change the app title and theme seed color
   - Add a second `Text` widget under the counter (forces them to touch `Column.children`)
   - Stretch: make the counter decrement with a second FAB
9. **Review & comprehension check** — review their edits; ask e.g. "what does `setState` actually do?", "why is `MyHomePage` stateful but `MyApp` stateless?", "what's the pubspec equivalent of package.json's dependencies?"

### Explicitly out of scope for M1
No packages, no Firebase, no permissions, no contacts, no custom UI. The Speed Dial UI itself starts in M4–M5.

## Verification

- `flutter doctor` shows a healthy Android toolchain (no blocking issues)
- `flutter run` launches the counter app on the Android emulator; hot reload works (edit → `r` → UI updates without restart)
- `flutter analyze` passes clean
- Repo has an initial git commit containing the scaffold + `BACKLOG.md` + `CLAUDE.md`
- User has completed the exercise and answered the comprehension questions
