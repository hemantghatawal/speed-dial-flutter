# Speed Dial — Technical Blueprint

**Version:** 1.0 · **Date:** 2026-07-02 · **Status:** Planning (no implementation yet)
**Platform:** Flutter (Android-first, iOS-compatible architecture) · **Backend:** Firebase

---

## 1. Product Overview

Speed Dial is a mobile app that gives users one-tap access to the people who matter most. Users pick a small set of contacts from their device, arrange them on a customizable grid, and call them with a single tap on the contact's photo. The curated list — and every preference that shapes it — syncs across the user's devices through Firebase, while the full device contact book never leaves the phone.

**Value proposition:**
- **Speed:** call anyone important in ≤ 2 taps from app launch (≤ 1 tap from a home-screen widget).
- **Continuity:** sign in on a new phone and your grid, labels, notes, and layout are already there.
- **Privacy:** only explicitly selected contacts are stored in the cloud; the device contact list is read on demand and never uploaded.

**Target users:** anyone who calls the same 5–30 people repeatedly — families, elderly users (large cards, high contrast, big text), field workers, small-business owners.

**Design language:** Material 3 with dynamic color (Material You), light/dark/system themes, smooth implicit animations, responsive from small phones to tablets.

---

## 2. Functional Requirements

### FR-1 Authentication
- FR-1.1 Sign in with Google (Firebase Auth).
- FR-1.2 Session persists across app restarts until explicit logout.
- FR-1.3 Logout clears in-memory state, local caches of cloud data, and security credentials.
- FR-1.4 Profile screen shows name, email, photo, last-synced time; allows sign-out and account deletion request.

### FR-2 Permissions
- FR-2.1 Request `READ_CONTACTS` before opening the contact picker (just-in-time, with a rationale screen first).
- FR-2.2 Request `CALL_PHONE` before the first direct call (only if the user enables "direct call" — the default dialer-based flow needs no permission).
- FR-2.3 Handle denied → show inline rationale + retry; permanently denied → deep-link to app settings.
- FR-2.4 Permission status screen listing each permission, its state, and a fix action.
- FR-2.5 App remains usable without contacts permission (manual number entry is a future enhancement; for v1 the picker is gated but existing synced contacts still work).

### FR-3 Contact Management
- FR-3.1 Read device contacts (name, phones, photo thumbnail) via a paginated, searchable picker.
- FR-3.2 Contacts with multiple numbers: user selects the preferred number; all numbers stored so preference can change later.
- FR-3.3 Add to Speed Dial with optional nickname, notes, labels (Family / Friends / Work / Emergency), favorite flag.
- FR-3.4 Edit any Speed Dial field; remove with confirmation (undo snackbar, 5 s window).
- FR-3.5 Drag-and-drop reorder on the grid; new order persists and syncs.
- FR-3.6 Only selected contacts are stored in Firestore. The full device list is never uploaded (hard privacy rule enforced at repository level: no API path exists to batch-write device contacts).

### FR-4 Calling
- FR-4.1 Tap on card avatar → call preferred number (dialer intent by default; direct call if enabled + permitted).
- FR-4.2 Optional confirmation dialog before calling (preference, default off).
- FR-4.3 Long-press card → context menu: Call · SMS · WhatsApp · Edit · Delete.
- FR-4.4 Invalid/unlaunchable numbers → user-facing error with the offending number shown.
- FR-4.5 Every successful call intent increments `callCount` and sets `lastCalledAt`.

### FR-5 Home Screen
- FR-5.1 Time-aware greeting ("Good morning, Kanishk").
- FR-5.2 Search bar (name, nickname, number) with label/favorite filter chips and recent searches.
- FR-5.3 Responsive Speed Dial grid (2–4 columns, user-configured) or list layout.
- FR-5.4 States: empty (illustrated CTA to add first contact), loading (skeleton grid), error (message + retry), pull-to-refresh (forces sync).

### FR-6 Grid & Card Customization
- FR-6.1 Columns: 2–4, live preview, animated grid transition (`AnimatedSwitcher`/implicit grid animation), cards auto-resize.
- FR-6.2 Card options: size (compact/regular/large), shape (rounded/circle/squircle), show/hide name, show/hide number, avatar size, grid vs list, background style (solid/tinted/label-color).
- FR-6.3 All of FR-6 persists locally (instant) and syncs to Firestore (cross-device).

### FR-7 Appearance & Accessibility
- FR-7.1 Theme: light / dark / system; accent color picker (+ Material You dynamic color on Android 12+).
- FR-7.2 Font scale setting layered on top of OS text scaling; high-contrast mode.
- FR-7.3 Languages: English, Hindi (extensible ARB-based l10n).
- FR-7.4 Haptic feedback toggle; animations toggle (also respects OS "reduce motion").
- FR-7.5 Full screen-reader support: semantic labels on every card ("Call Mom, mobile, favorite"), focus order, 48 dp touch targets.

### FR-8 Search & History
- FR-8.1 Search across name, nickname, normalized phone number.
- FR-8.2 Filters: by label, favorites-only; combinable with search.
- FR-8.3 Recent searches (local, last 10, clearable).
- FR-8.4 Usage: recently called list, most called ranking, per-contact call counter + last-called timestamp.

### FR-9 Cloud Sync
- FR-9.1 Automatic real-time sync via Firestore listeners; offline queue via Firestore persistence.
- FR-9.2 Manual "Sync now" action; visible last-synced timestamp and sync-state indicator.
- FR-9.3 Conflict policy: last-write-wins at field granularity for preferences (merge writes), last-write-wins at document granularity for contacts, dedicated single-document write for ordering.

### FR-10 Backup & Restore
- FR-10.1 Export Speed Dial (contacts + preferences) as versioned JSON via share sheet / file save.
- FR-10.2 Import JSON with schema validation, preview, and merge/replace choice.
- FR-10.3 Restore from cloud = re-login sync (explicit "Restore" button on empty state for signed-in users).

### FR-11 Notifications (all local, opt-in per type)
- FR-11.1 Birthday reminders (birthday stored per contact, optional).
- FR-11.2 "Haven't called recently" nudge (threshold configurable: 2 weeks / 1 month / off).
- FR-11.3 Sync-completed notification (off by default; useful after big restores).

### FR-12 Android Platform Features
- FR-12.1 Home-screen widget: top-N grid, tap-to-call (via `home_widget`).
- FR-12.2 Dynamic app shortcuts: long-press app icon → top 4 most-called (via `quick_actions`).
- FR-12.3 Material You dynamic theming.
- FR-12.4 Direct-call quick shortcuts pinned to launcher (future: FR under Android 8+ pinned shortcuts).

### FR-13 Security
- FR-13.1 Optional app lock: PIN (stored as salted hash in secure storage, device-local, never synced).
- FR-13.2 Biometric unlock (fingerprint/face via `local_auth`) as PIN alternative once PIN is set.
- FR-13.3 Lock triggers: app launch and return-from-background after configurable timeout.
- FR-13.4 Secure logout: revoke Google session, clear Firestore local cache, wipe secure storage keys, cancel scheduled notifications.

---

## 3. Non-Functional Requirements

| Category | Requirement |
|---|---|
| Performance | Cold start → interactive home ≤ 2 s on mid-range device; tap-to-dial intent ≤ 300 ms; grid reorder at 60 fps |
| Offline | Full read + mutate capability offline; changes replay automatically on reconnect |
| Cost | ≤ ~10 Firestore reads per typical session (see §8.5); reorder = 1 write |
| Privacy | Device contact book never uploaded; cloud stores only user-selected contacts; PIN never leaves device |
| Reliability | No data loss on crash mid-edit (Firestore local persistence); idempotent sync |
| Scalability | Schema and rules support millions of users with zero cross-user queries |
| Accessibility | WCAG-aligned contrast in high-contrast mode; TalkBack/VoiceOver coverage; min 48 dp targets |
| Testability | Repositories and services behind interfaces; ≥ 80 % coverage on domain + application layers |
| Maintainability | Feature-first modules, generated immutable models, lint-enforced conventions (`very_good_analysis`) |
| Compatibility | Android 8.0+ (API 26); iOS 14+ (calling falls back to `tel:` URL; widget/shortcuts Android-only in v1) |

---

## 4. Feature Modules

The codebase is organized around these modules (each maps to a folder in §9):

| Module | Contents |
|---|---|
| `auth` | Google Sign-In, session, profile, logout, account deletion |
| `permissions` | Permission service, rationale screens, status screen |
| `contacts` | Device contact reading, picker, search within picker |
| `speed_dial` | Speed dial CRUD, ordering, labels, favorites, home grid, search/filter |
| `calling` | Call/SMS/WhatsApp launching, confirmation, call logging |
| `settings` | Appearance, grid/card customization, language, behavior toggles |
| `sync` | Sync status, manual sync, last-synced tracking, conflict metadata |
| `backup` | JSON export/import, restore flow |
| `security` | PIN, biometrics, lock screen, lock lifecycle |
| `notifications` | Local notification scheduling (birthdays, nudges, sync) |
| `history` | Recent calls, most-called, recent searches |
| `widgets_platform` | Home-screen widget + app shortcuts bridge |
| `onboarding` | First-run walkthrough, permission education |

---

## 5. User Flows

### 5.1 First launch → first call
```
App start → Splash (auth check)
 └─ not signed in → Onboarding (3 slides: value, privacy, sync)
     → Google Sign-In → success
     → Home (empty state) → "Add your first contact"
     → Contacts-permission rationale → system dialog → granted
     → Contact Picker (search, select) 
     → [multiple numbers?] Number selector sheet
     → Contact Editor (nickname/labels/notes optional) → Save
     → Home grid shows card → Tap avatar → dialer opens
```

### 5.2 Returning user, second device
```
Install → Sign in with same Google account
 → Firestore listener delivers speedDial + preferences + ordering
 → Home renders full grid with user's layout, theme, language
 → (No contacts permission needed to *call*; only needed to add new ones)
```

### 5.3 Call a contact
```
Home → tap avatar
 → [confirmBeforeCall?] dialog → confirm
 → [directCallEnabled && CALL_PHONE granted?] direct call intent
    else tel: dialer intent
 → log usage (callCount++, lastCalledAt) → fire-and-forget Firestore update
Failure paths: invalid number → snackbar with number; intent failure → error dialog
```

### 5.4 Long-press actions
```
Home → long-press card → bottom sheet
 ├─ Call            → flow 5.3
 ├─ Message (SMS)   → sms: intent
 ├─ WhatsApp        → wa.me/<normalized E.164> via url_launcher (graceful "not installed" error)
 ├─ Edit            → Contact Editor
 └─ Delete          → confirm → optimistic remove + undo snackbar → Firestore delete + ordering update
```

### 5.5 Reorder
```
Home → long-press-drag card → drop
 → local order list updated instantly (optimistic)
 → single write to settings/ordering doc (debounced 500 ms for rapid successive drags)
```

### 5.6 Grid customization
```
Settings → Appearance → "Cards per row" slider (2–4)
 → preview grid animates immediately (local state)
 → persisted to SharedPreferences (instant next boot)
 → merged into Firestore preferences doc (debounced)
```

### 5.7 Permission denied recovery
```
Any gated action → status check
 ├─ denied            → rationale screen → re-request
 └─ permanentlyDenied → explainer + "Open Settings" (app settings deep link)
     → on resume, re-check status → continue original action if now granted
```

### 5.8 App lock
```
Cold start / resume after timeout → Lock screen
 ├─ biometric prompt (if enabled) → success → Home
 └─ PIN entry → verify against secure-storage hash → Home
 Forgot PIN → sign out & sign back in (documented tradeoff; PIN is device-local)
```

### 5.9 Backup / restore
```
Export: Settings → Backup → Export JSON → generate versioned JSON → share sheet
Import: Settings → Backup → Import → file picker → validate schema
 → preview (N contacts, prefs?) → choose Merge | Replace → apply → sync
Cloud restore: Home empty state (signed in) → "Restore from cloud" → force server fetch
```

---

## 6. Screen List

| # | Screen | Route | Notes |
|---|---|---|---|
| 1 | Splash / Bootstrap | `/splash` | Auth + lock check, then redirect |
| 2 | Onboarding | `/onboarding` | 3 slides, first run only |
| 3 | Sign In | `/sign-in` | Google button, privacy note |
| 4 | Lock Screen | `/lock` | PIN pad + biometric |
| 5 | Home | `/` | Greeting, search, grid, FAB |
| 6 | Contact Picker | `/contacts/pick` | Device contacts, search, permission-gated |
| 7 | Number Selector | (bottom sheet) | Shown when contact has >1 number |
| 8 | Contact Editor | `/speed-dial/edit/:id` and `/speed-dial/new` | Nickname, number choice, labels, notes, birthday, favorite |
| 9 | Contact Details | `/speed-dial/:id` | Full info, usage stats, actions |
| 10 | Search Results | (Home in search mode) | Same route, stateful overlay |
| 11 | Settings Hub | `/settings` | Sections index |
| 12 | Appearance Settings | `/settings/appearance` | Theme, accent, font, grid/card customization with live preview |
| 13 | Behavior Settings | `/settings/behavior` | Confirm-before-call, direct call, haptics, animations |
| 14 | Language Settings | `/settings/language` | EN / HI |
| 15 | Notifications Settings | `/settings/notifications` | Per-type toggles + thresholds |
| 16 | Security Settings | `/settings/security` | PIN setup/change, biometric toggle, lock timeout |
| 17 | Permissions Status | `/settings/permissions` | Each permission + fix action |
| 18 | Backup & Restore | `/settings/backup` | Export / import / cloud restore |
| 19 | Sync Status | `/settings/sync` | Last synced, manual sync, pending changes |
| 20 | Profile | `/profile` | Account info, sign out, delete account |
| 21 | History | `/history` | Recent + most-called tabs |
| 22 | About / Licenses | `/settings/about` | Version, OSS licenses |

---

## 7. Navigation Map (GoRouter)

```
GoRouter (refreshListenable: authState + lockState)
│
├─ redirect logic (global):
│    unauthenticated  → /sign-in   (unless /onboarding)
│    first run        → /onboarding
│    locked           → /lock
│    authenticated on /sign-in → /
│
├─ /splash
├─ /onboarding
├─ /sign-in
├─ /lock
│
└─ ShellRoute (bottom nav / rail on tablets: Home · History · Settings)
    ├─ /                        Home
    │    ├─ /contacts/pick      (fullscreen dialog page)
    │    ├─ /speed-dial/new
    │    ├─ /speed-dial/:id     Details
    │    └─ /speed-dial/edit/:id
    ├─ /history
    ├─ /settings
    │    ├─ /settings/appearance
    │    ├─ /settings/behavior
    │    ├─ /settings/language
    │    ├─ /settings/notifications
    │    ├─ /settings/security
    │    ├─ /settings/permissions
    │    ├─ /settings/backup
    │    ├─ /settings/sync
    │    └─ /settings/about
    └─ /profile
```

Deep links: `speeddial://call/{contactId}` (from widget/shortcuts) → lock check → call flow, no UI beyond confirmation if enabled.

---

## 8. Firestore Database Schema

### 8.1 Collections

```
users/{uid}                                   ← profile + metadata (1 doc)
users/{uid}/speedDial/{contactId}             ← one doc per speed dial contact
users/{uid}/settings/preferences              ← single doc, all synced preferences
users/{uid}/settings/ordering                 ← single doc, contact order array
```

`contactId` is a client-generated UUID v4 — **not** the device contact ID, because device IDs differ across devices. The device contact ID is stored as an optional link field per device.

### 8.2 Document shapes

**`users/{uid}`**
```jsonc
{
  "displayName": "Kanishk K",
  "email": "ghatawal35@gmail.com",
  "photoUrl": "https://...",
  "createdAt": <serverTimestamp>,
  "lastLoginAt": <serverTimestamp>,
  "schemaVersion": 1,                // for future migrations
  "contactCount": 12                 // denormalized, maintained client-side
}
```

**`users/{uid}/speedDial/{contactId}`**
```jsonc
{
  "displayName": "Mom",
  "nickname": "Maa",                          // nullable
  "phoneNumbers": [
    { "label": "mobile", "number": "+91 98765 43210", "normalized": "+919876543210" },
    { "label": "home",   "number": "011-2345678",     "normalized": "+91112345678" }
  ],
  "preferredNumber": "+919876543210",         // normalized E.164
  "photo": {                                   // nullable
    "storagePath": "users/{uid}/photos/{contactId}.jpg",  // Firebase Storage, resized ≤ 256px
    "updatedAt": <timestamp>
  },
  "labels": ["family", "emergency"],           // enum values, max 4
  "notes": "Call every Sunday",                // nullable, ≤ 500 chars
  "isFavorite": true,
  "birthday": { "month": 4, "day": 16 },       // nullable; no year needed
  "callCount": 47,                             // FieldValue.increment
  "lastCalledAt": <timestamp|null>,
  "createdAt": <serverTimestamp>,
  "updatedAt": <serverTimestamp>
}
```

**`users/{uid}/settings/preferences`** (always written with `SetOptions(merge: true)` so devices editing different fields don't clobber each other)
```jsonc
{
  "appearance": {
    "themeMode": "system",                     // light | dark | system
    "accentColor": "dynamic",                  // "dynamic" or ARGB hex
    "fontScale": 1.0,                          // 0.85–1.4
    "highContrast": false,
    "language": "en"                           // en | hi
  },
  "grid": {
    "columns": 3,                              // 2–4
    "layout": "grid",                          // grid | list
    "cardSize": "regular",                     // compact | regular | large
    "cardShape": "rounded",                    // rounded | circle | squircle
    "showNames": true,
    "showNumbers": false,
    "avatarSize": "large",
    "backgroundStyle": "tinted"                // solid | tinted | labelColor
  },
  "behavior": {
    "confirmBeforeCall": false,
    "directCall": false,                       // requires CALL_PHONE
    "haptics": true,
    "animations": true
  },
  "notifications": {
    "birthdays": false,
    "staleContactNudge": "off",                // off | 2w | 1m
    "syncCompleted": false
  },
  "updatedAt": <serverTimestamp>
}
```
Device-local settings that are deliberately **not** synced: PIN hash, biometric toggle, lock timeout (secure storage), recent searches, recent-call history detail (local DB).

**`users/{uid}/settings/ordering`**
```jsonc
{
  "order": ["uuid-3", "uuid-1", "uuid-7", ...],   // full contactId array
  "updatedAt": <serverTimestamp>
}
```

**Why an ordering doc instead of a `position` field per contact:** a drag reorder touches many positions; with per-doc positions that's N writes (or fractional-index bookkeeping). A single array doc makes any reorder exactly **1 write** and gives atomic, conflict-free ordering (last reorder wins wholesale — the correct semantic). Speed dial lists are small (≤ ~100 IDs ≈ a few KB), far under the 1 MiB doc limit. Client reconciles defensively: contacts missing from the array append at the end; stale IDs are ignored.

### 8.3 Firebase Storage (optional, only for custom photos)

```
users/{uid}/photos/{contactId}.jpg    ← ≤ 256×256 JPEG, ~10–30 KB
```
Default behavior re-reads the photo from the device contact (free, private). Storage is used only when the user sets a custom photo or wants photos to sync cross-device (opt-in), keeping Storage usage near zero for most users.

### 8.4 Security Rules (design)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;

      match /speedDial/{contactId} {
        allow read, delete: if isOwner(uid);
        allow create, update: if isOwner(uid)
          && request.resource.data.displayName is string
          && request.resource.data.displayName.size() > 0
          && request.resource.data.phoneNumbers is list
          && request.resource.data.phoneNumbers.size() > 0
          && request.resource.data.phoneNumbers.size() <= 10
          && (!('notes' in request.resource.data) || request.resource.data.notes.size() <= 500)
          && (!('labels' in request.resource.data) ||
               request.resource.data.labels.hasOnly(['family','friends','work','emergency']));
      }
      match /settings/{docId} {
        allow read, write: if isOwner(uid) && docId in ['preferences','ordering'];
      }
    }
    function isOwner(uid) { return request.auth != null && request.auth.uid == uid; }
  }
}
```
Storage rules mirror this: `users/{uid}/photos/**` readable/writable only by owner, max upload size 200 KB, content type `image/*`.

### 8.5 Read/write budget

| Operation | Cost |
|---|---|
| Session start (cache warm) | 0–3 reads (listeners serve from cache; only deltas billed) |
| Fresh install sync | N contact docs + 2 settings docs + 1 user doc |
| Add/edit/delete contact | 1 write (+1 ordering write on add/delete) |
| Reorder (any size) | 1 write (debounced) |
| Preference change | 1 merge write (debounced 1 s) |
| Call logged | 1 write (`increment` + timestamp; batched if offline) |

No composite indexes required in v1: the app fetches the whole `speedDial` collection (small by design) and does search/filter/sort in memory. This is both the cheapest and the most flexible approach at this scale.

---

## 9. Folder Structure (feature-first)

```
speed_dial/
├── android/ · ios/ · assets/ (icons, illustrations, lottie)
├── lib/
│   ├── main.dart                      # entry: bootstrap + ProviderScope
│   ├── bootstrap.dart                 # Firebase init, crash handling, run guards
│   ├── app/
│   │   ├── app.dart                   # MaterialApp.router, theme wiring
│   │   ├── router/
│   │   │   ├── app_router.dart        # GoRouter config + redirects
│   │   │   └── routes.dart            # route names/paths constants
│   │   └── theme/
│   │       ├── app_theme.dart         # M3 ColorScheme builders (light/dark/dynamic)
│   │       ├── app_typography.dart
│   │       └── theme_extensions.dart  # card shapes, spacing tokens
│   ├── core/
│   │   ├── config/                    # env config, feature flags, constants
│   │   ├── error/                     # AppException hierarchy, Result type, failure mapper
│   │   ├── logging/                   # Talker setup, log helpers
│   │   ├── services/                  # cross-cutting device services
│   │   │   ├── connectivity_service.dart
│   │   │   ├── haptics_service.dart
│   │   │   ├── local_notifications_service.dart
│   │   │   ├── secure_storage_service.dart
│   │   │   └── phone_number_service.dart   # normalization to E.164
│   │   ├── storage/                   # Hive/shared_prefs wrappers (local KV + boxes)
│   │   ├── utils/                     # formatters, debouncer, extensions
│   │   └── widgets/                   # shared UI: AppScaffold, EmptyState, ErrorView,
│   │                                  #   SkeletonLoader, ConfirmDialog, LabelChip, Avatar
│   ├── features/
│   │   ├── auth/
│   │   │   ├── data/                  # auth_repository_impl.dart, google_auth_service.dart
│   │   │   ├── domain/                # app_user.dart, auth_repository.dart (interface)
│   │   │   ├── application/           # auth_controller.dart, auth_state provider
│   │   │   └── presentation/          # sign_in_screen.dart, profile_screen.dart
│   │   ├── onboarding/
│   │   ├── permissions/
│   │   │   ├── application/           # permission_controller.dart
│   │   │   ├── data/                  # permission_service.dart (permission_handler wrapper)
│   │   │   └── presentation/          # rationale_screen.dart, permissions_status_screen.dart
│   │   ├── contacts/                  # DEVICE contacts (read-only)
│   │   │   ├── data/                  # device_contacts_repository_impl.dart (flutter_contacts)
│   │   │   ├── domain/                # device_contact.dart, repository interface
│   │   │   ├── application/           # contact_picker_controller.dart (search, paging)
│   │   │   └── presentation/          # contact_picker_screen.dart, number_selector_sheet.dart
│   │   ├── speed_dial/                # CLOUD contacts (the product core)
│   │   │   ├── data/                  # speed_dial_repository_impl.dart (Firestore),
│   │   │   │                          #   ordering_repository_impl.dart, dtos/
│   │   │   ├── domain/                # speed_dial_contact.dart, contact_label.dart,
│   │   │   │                          #   repository interfaces
│   │   │   ├── application/           # speed_dial_controller.dart (stream + optimistic ops),
│   │   │   │                          #   ordered_contacts_provider.dart,
│   │   │   │                          #   search_filter_controller.dart
│   │   │   └── presentation/          # home_screen.dart, speed_dial_grid.dart,
│   │   │                              #   contact_card.dart, contact_editor_screen.dart,
│   │   │                              #   contact_details_screen.dart, long_press_menu.dart
│   │   ├── calling/
│   │   │   ├── data/                  # call_launcher_service.dart (url_launcher / intents)
│   │   │   ├── application/           # call_controller.dart (permission + confirm + log)
│   │   │   └── presentation/          # call_confirm_dialog.dart
│   │   ├── settings/
│   │   │   ├── data/                  # preferences_repository_impl.dart (local + Firestore merge)
│   │   │   ├── domain/                # user_preferences.dart (+ sub-models), interface
│   │   │   ├── application/           # preferences_controller.dart, theme_provider.dart,
│   │   │   │                          #   locale_provider.dart
│   │   │   └── presentation/          # settings screens (§6 #11–15, 22), grid_preview.dart
│   │   ├── sync/
│   │   │   ├── application/           # sync_status_controller.dart (pending writes, connectivity)
│   │   │   └── presentation/          # sync_status_screen.dart, sync_indicator.dart
│   │   ├── backup/
│   │   │   ├── data/                  # backup_codec.dart (versioned JSON), file_service.dart
│   │   │   ├── application/           # backup_controller.dart
│   │   │   └── presentation/          # backup_screen.dart, import_preview_sheet.dart
│   │   ├── security/
│   │   │   ├── data/                  # pin_repository.dart (secure storage), biometric_service.dart
│   │   │   ├── application/           # app_lock_controller.dart (lifecycle observer)
│   │   │   └── presentation/          # lock_screen.dart, pin_setup_screen.dart, security_settings_screen.dart
│   │   ├── history/
│   │   │   ├── data/                  # call_history_local_repository.dart (Hive)
│   │   │   ├── application/           # history_controller.dart, recent_searches_provider.dart
│   │   │   └── presentation/          # history_screen.dart
│   │   ├── notifications/
│   │   │   └── application/           # reminder_scheduler.dart (birthday & nudge planning)
│   │   └── widgets_platform/
│   │       ├── data/                  # home_widget_service.dart, quick_actions_service.dart
│   │       └── application/           # widget_sync_controller.dart (push top-N to widget)
│   ├── l10n/                          # app_en.arb, app_hi.arb (flutter gen-l10n)
│   └── firebase_options.dart          # flutterfire configure output
├── test/                              # mirrors lib/ (unit + widget)
├── integration_test/
├── firebase/
│   ├── firestore.rules
│   ├── firestore.indexes.json
│   └── storage.rules
├── analysis_options.yaml              # very_good_analysis + custom rules
└── pubspec.yaml
```

**Layer contract inside each feature:**
- `domain/` — pure Dart: entities (freezed), repository **interfaces**. No Flutter/Firebase imports.
- `data/` — repository implementations, DTOs, service adapters. The only layer that touches Firebase/plugins.
- `application/` — Riverpod controllers/providers: orchestration, optimistic updates, debouncing.
- `presentation/` — widgets/screens. Reads providers, dispatches intents. No repository access.

Dependency direction: `presentation → application → domain ← data`. Cross-feature access goes through `application`-layer providers only.

---

## 10. State Management Architecture

**Decision: Riverpod (hooks_riverpod + riverpod_generator, code-gen style).** Justification vs alternatives:

- **vs Bloc:** Bloc's event/state ceremony pays off for complex event-sourced flows; this app is dominated by *reactive streams* (Firestore listeners) and *derived state* (ordered + filtered + searched grid). Riverpod expresses both natively (`StreamProvider`, provider composition) with far less boilerplate, and its compile-time safe dependency graph doubles as the DI container — no separate `get_it` needed.
- **vs Provider:** Riverpod is its successor — compile-safe, testable without `BuildContext`, supports `autoDispose`/`family`.
- **Code-gen (`@riverpod`)** gives type-safe providers, less manual wiring, and consistent style.

### Provider graph (core slice)

```
firebaseAuthProvider ─→ authStateProvider (Stream<AppUser?>)
        │                       │
        │                       ├─→ GoRouter redirect (refreshListenable)
        │                       └─→ userScopedProviders (family by uid)
        ▼
speedDialRepositoryProvider ─→ speedDialContactsProvider   Stream<List<Contact>>
orderingRepositoryProvider  ─→ contactOrderProvider        Stream<List<String>>
                                     │
        ┌────────────────────────────┴──────────────┐
        ▼                                           ▼
orderedContactsProvider (derived, pure)   searchFilterController (Notifier)
        └───────────────┬───────────────────────────┘
                        ▼
        visibleContactsProvider (derived: order ⊕ search ⊕ filters)
                        ▼
                 HomeScreen grid

preferencesRepositoryProvider ─→ preferencesProvider (Stream, seeded from local cache)
        ├─→ themeProvider / localeProvider / gridConfigProvider (select() slices)
appLockControllerProvider (Notifier + WidgetsBindingObserver)
syncStatusProvider (connectivity ⊕ Firestore pending-writes metadata)
callControllerProvider (imperative: permissions → confirm → launch → log)
```

**Patterns:**
- **Optimistic updates:** controllers mutate a local overlay immediately (reorder, delete-with-undo, toggle favorite), then persist; the Firestore stream reconciles. Firestore's latency compensation covers most cases automatically.
- **Debouncing:** ordering writes (500 ms) and preference writes (1 s) via a shared `Debouncer` util.
- **`select()`** everywhere on the preferences doc so a haptics toggle doesn't rebuild the grid.
- **DI/testing:** every repository/service is a provider; tests override with fakes via `ProviderContainer(overrides: [...])`.

### Error handling & logging
- Sealed `AppException` hierarchy (`NetworkException`, `PermissionException`, `AuthException`, `ValidationException`, `PlatformActionException`) — data layer maps raw errors into these; UI maps them to localized messages via one `failureToMessage(context, e)` function.
- `AsyncValue` carries loading/error states to the UI; global `ProviderObserver` logs state errors.
- **Logging:** `talker` + `talker_riverpod_logger` in debug; Crashlytics (`firebase_crashlytics`) for release crash + non-fatal reporting. No PII (numbers/names) in logs — enforced by logging helpers that redact.

---

## 11. Data Flow

### Read path (home grid)
```
Firestore speedDial (server) 
  ⇄ Firestore local persistence (disk cache, offline source)
    → snapshots() stream → SpeedDialRepository (DTO→entity)
      → speedDialContactsProvider ⊕ contactOrderProvider ⊕ filters
        → visibleContactsProvider → grid widgets
```
First frame renders from disk cache (no spinner on warm start); server deltas stream in.

### Write path (e.g., edit contact)
```
UI intent → controller: validate → optimistic entity update
  → repository.write() → Firestore SDK
      ├─ online:  server ack → serverTimestamp resolves → stream confirms
      └─ offline: queued in persistence → syncs on reconnect (automatic)
Errors → revert optimistic state + surface localized message
```

### Preferences dual-write
```
change → in-memory provider (instant UI)
       → SharedPreferences (instant next cold start, prevents theme flash)
       → debounced Firestore merge write (cross-device)
Remote change → Firestore stream → provider → SharedPreferences refresh
```

### Platform-out flows
```
speedDial change → widget_sync_controller → home_widget (render top-N) 
                                          → quick_actions (top 4 most-called)
call tap on widget → deep link speeddial://call/{id} → app (lock check) → call flow
```

---

## 12. Package Recommendations

| Package | Purpose | Rationale |
|---|---|---|
| `hooks_riverpod`, `riverpod_annotation` + `riverpod_generator` | State mgmt + DI | §10; compile-safe graph, stream-native |
| `go_router` | Navigation | Declarative, redirect-based auth/lock guards, deep links, shell routes |
| `firebase_core`, `firebase_auth`, `google_sign_in` | Auth | Required stack |
| `cloud_firestore` | Data + offline | Built-in persistence removes need for a custom sync engine |
| `firebase_storage` | Custom photos (opt-in) | Only if photo sync enabled; near-zero cost otherwise |
| `firebase_crashlytics`, `firebase_analytics` | Observability | Crash triage; funnel metrics (opt-in, anonymized) |
| `flutter_contacts` | Device contacts | Most actively maintained; photos, multiple numbers, granular properties |
| `permission_handler` | Permissions | De-facto standard; `openAppSettings()` for permanently-denied |
| `url_launcher` | Dialer (`tel:`), SMS (`sms:`), WhatsApp (`https://wa.me/`) | Zero-permission default call path; safest cross-platform |
| `android_intent_plus` | Direct call (`ACTION_CALL`) when user opts in | Preferred over `flutter_phone_direct_caller` (thin, better maintained); iOS falls back to `tel:` |
| `flutter_reorderable_grid_view` | Drag-and-drop grid | Actively maintained, animated reorder for GridView (core lacks grid reorder) |
| `freezed` + `json_serializable` | Models | Immutable entities, unions for states, safe copyWith |
| `shared_preferences` | Fast local prefs cache | Prevents theme/locale flash on boot |
| `hive_ce` | Local-only data (call history, recent searches) | Fast, no native deps; `_ce` fork is the maintained line |
| `flutter_secure_storage` | PIN hash, sensitive flags | Keystore/Keychain-backed |
| `local_auth` | Biometrics | Official; fingerprint + face |
| `flutter_local_notifications` + `flutter_timezone` | Reminders | All notifications are local — no FCM/server needed in v1 |
| `home_widget` | Android home-screen widget | Standard Flutter↔widget bridge |
| `quick_actions` | Dynamic app shortcuts | Official plugin |
| `dynamic_color` | Material You | Official; wallpaper-derived ColorScheme |
| `flutter_localizations` + `intl` (gen-l10n) | EN/HI l10n | First-party, ARB-based, no runtime dep |
| `phone_numbers_parser` | E.164 normalization | Pure Dart (no libphonenumber native binding); critical for wa.me + dedupe + search |
| `connectivity_plus` | Sync indicator input | Distinguish offline vs error |
| `share_plus` + `file_picker` | JSON export/import | Standard pickers/share sheet |
| `cached_network_image` | Storage photo rendering | Disk cache for avatar downloads |
| `flutter_animate` | Polish animations | Concise, respects animations toggle |
| `talker_flutter` (+ riverpod/dio loggers) | Logging | In-app log viewer for debug builds |
| `very_good_analysis` | Lints | Strict, widely adopted ruleset |
| `mocktail`, `fake_cloud_firestore`, `firebase_auth_mocks` | Testing | Repository + controller tests without emulators; Firebase Emulator Suite for integration tests |

Deliberately **excluded:** `get_it`/`injectable` (Riverpod covers DI), `bloc`, `drift` (no relational queries needed), FCM (no server-sent pushes in v1), `easy_localization` (gen-l10n suffices).

---

## 13. Security Considerations

1. **Data isolation:** Firestore/Storage rules restrict every path to `request.auth.uid == uid`; no shared or public collections exist. Rules also validate shape/size to block abuse (oversized notes, bogus labels).
2. **Privacy boundary:** the repository layer exposes no API to upload the device contact list; only single, user-selected `SpeedDialContact` entities can be written. This is a code-review-enforced invariant plus an integration test.
3. **App lock:** PIN stored as salted SHA-256 hash in `flutter_secure_storage` (Keystore-backed), device-local by design (a synced PIN would leak across devices and complicate recovery). Biometric gate via `local_auth` with PIN fallback. Lock state re-evaluated on lifecycle resume.
4. **Secure logout:** `GoogleSignIn.disconnect()` + `FirebaseAuth.signOut()`, `FirebaseFirestore.terminate()` + `clearPersistence()`, wipe Hive boxes + secure storage, cancel scheduled notifications, clear widget data.
5. **Transport & at-rest:** Firebase uses TLS + at-rest encryption by default. Local Firestore cache is app-sandboxed; the extra-sensitive secrets (PIN) live in hardware-backed storage.
6. **Logging hygiene:** redaction helpers strip phone numbers/names; Crashlytics collects no contact data; Analytics events carry counts, never identities.
7. **Auth hardening:** Google Sign-In only (no password surface); optional App Check (Play Integrity) to keep non-app clients out of Firestore.
8. **Account deletion:** in-app flow deletes the Firestore subtree + Storage folder, then the Auth user (re-auth prompt as required) — Play Store data-deletion policy compliance.
9. **Deep links:** `speeddial://call/{id}` validates the ID against the user's own list and still respects app lock + confirmation settings, so a malicious link cannot dial arbitrary numbers.

---

## 14. Offline Synchronization Strategy

**Foundation:** Cloud Firestore offline persistence (enabled with unlimited cache size) is the sync engine — no hand-rolled queue.

- **Reads offline:** listeners serve the disk cache; UI is fully functional. `SnapshotMetadata.isFromCache` + `hasPendingWrites` feed the sync indicator ("Synced ✓" / "Pending changes…" / "Offline").
- **Writes offline:** all mutations queue locally and replay in order on reconnect. Idempotent by construction (set/merge/delete + `FieldValue.increment` for call counts).
- **Conflict handling (two devices edit while offline):**
  - *Contacts:* document-granularity last-write-wins — acceptable because a single user rarely edits the same contact on two devices simultaneously; `updatedAt` serverTimestamp makes the winner deterministic.
  - *Preferences:* field-granularity merge writes (device A changes theme, device B changes columns → both survive).
  - *Ordering:* whole-array last-write-wins — the *intended* semantic for ordering (a merge of two orders is meaningless). Client reconciliation handles adds/removes that raced the reorder (append missing, drop stale).
  - *Counters:* `increment` operations are commutative — counts from both devices sum correctly.
- **Manual sync:** "Sync now" runs a `get(GetOptions(source: server))` on the three paths and awaits `waitForPendingWrites()`, then stamps `lastSyncedAt` locally.
- **Last-synced timestamp:** stored locally per device (a synced "last synced" is self-referential); shown on Home app bar menu + Sync screen.
- **Boot resilience:** app renders from cache before any network; auth token refresh failures degrade to read-only cached mode with a banner rather than a login wall.

---

## 15. Scalability Considerations

- **Data model scales per-user, not globally:** every query is scoped to `users/{uid}`; no fan-out, no cross-user indexes, no hot documents. 10 users or 10 M users hit identical query shapes.
- **Small-collection strategy:** speed dial is bounded (soft cap 100 contacts, enforced in rules + UI) so full-collection reads with in-memory search/filter stay optimal — no composite indexes, no pagination complexity, minimal reads.
- **Write amplification kept flat:** ordering doc (1 write per reorder), debounced preferences, incremental counters.
- **Schema evolution:** `schemaVersion` on the user doc + tolerant DTO parsing (unknown fields ignored, missing fields defaulted) allows staged migrations; a client-side migrator runs on version mismatch.
- **Codebase scaling:** feature-first modules with enforced layer boundaries mean features are added as sibling folders; `core/` stays thin. If the team grows, features can be split into local packages (melos monorepo) without moving files across layers.
- **Cost ceiling:** with the §8.5 budget, a daily-active user costs ~a few hundred reads/writes per *month* — comfortably inside Firestore free tier for early growth.
- **Future backend needs** (e.g., scheduled cross-device notifications, shared family circles) slot in as Cloud Functions + FCM without schema changes.

---

## 16. Future Enhancements

- Manual contact entry (no contacts permission required at all).
- iOS parity: WidgetKit widget, Siri Shortcuts, CallKit-adjacent niceties.
- Shared circles: family members share an emergency speed dial list (adds `circles/{id}` collection + membership rules).
- Wear OS tile / watch app.
- Call-log integration (Android `READ_CALL_LOG`) for smarter "most called" — heavy Play-policy scrutiny, hence deferred.
- Contact photo sync default-on with server-side thumbnail generation (Cloud Function).
- Scheduled "call reminders" as calendar-style tasks; FCM-based cross-device reminder sync.
- In-app video-call launchers (WhatsApp video, Google Meet, FaceTime on iOS).
- Import from CSV / Google Contacts labels.
- Multiple grids/pages ("Work" page, "Family" page) with swipe navigation.

---

## 17. Development Roadmap

Phases are dependency-ordered; each ends in a shippable increment. Estimates assume one developer.

**Phase 0 — Foundation (week 1)**
Project scaffold, flavors (dev/prod) + separate Firebase projects, `flutterfire configure`, CI (analyze/test/build), lints, theme system (M3 light/dark/dynamic), l10n scaffold (EN), core error/logging/utils, GoRouter shell with placeholder screens.
*Exit: app boots to themed placeholder Home; CI green.*

**Phase 1 — Auth & Session (week 2)**
Google Sign-In, auth state stream, router redirects, splash/bootstrap, profile screen, secure logout, Firestore user doc creation, security rules v1 deployed + rules unit tests (emulator).
*Exit: sign in on two devices, both see their user doc; logout wipes state.*

**Phase 2 — Speed Dial Core (weeks 3–4) — the product spine**
Permissions module (contacts flow), contact picker (search, multi-number selection), speed dial CRUD in Firestore, contact editor (nickname/labels/notes/favorite), home grid (fixed 3-column v1), calling via `tel:` intent, empty/loading/error states, offline persistence enabled.
*Exit: pick → grid → tap → phone dials; works offline; syncs across devices.*

**Phase 3 — Ordering, Search, Long-press (week 5)**
Drag-and-drop reorder + ordering doc, optimistic updates + undo delete, search (name/nickname/number) + label/favorite filters, long-press menu (Call/SMS/WhatsApp/Edit/Delete), phone normalization service, call usage logging (count/lastCalledAt).
*Exit: full daily-driver home experience.*

**Phase 4 — Customization & Preferences Sync (week 6)**
Preferences doc + dual-write (SharedPreferences ⊕ Firestore), grid columns 2–4 with animated transitions, card customization set, appearance settings (theme/accent/font/contrast), behavior settings (confirm-call, haptics, animations), Hindi localization pass, pull-to-refresh + sync status screen/indicator.
*Exit: customization persists locally instantly and appears on a second device.*

**Phase 5 — Security & History (week 7)**
PIN setup/verify (secure storage), biometric unlock, lock lifecycle (launch/resume timeout), history module (recent/most-called from local Hive + synced counters), recent searches.
*Exit: app lock end-to-end; history screens live.*

**Phase 6 — Backup, Notifications, Direct Call (week 8)**
JSON export/import with versioned schema + merge/replace, cloud-restore CTA, birthday + stale-contact local notifications with settings, direct-call opt-in (`CALL_PHONE` flow + `android_intent_plus`), permissions status screen.
*Exit: full data portability; reminders firing.*

**Phase 7 — Android Platform Polish (week 9)**
Home-screen widget (top-N, tap-to-call deep link), dynamic app shortcuts (top 4), Material You verification across OEMs, deep-link → lock → call path hardening, accessibility audit (TalkBack, contrast, targets), tablet/foldable layout pass (nav rail, adaptive columns).
*Exit: feature-complete v1.0 release candidate.*

**Phase 8 — Hardening & Release (week 10)**
Crashlytics/Analytics wiring, App Check, performance profiling (cold start, grid fps), integration test suite on emulator matrix, Play Store assets + data-safety form + account-deletion flow, staged rollout.
*Exit: v1.0 on Play Store.*

**Cross-cutting definition of done (every phase):** unit tests for controllers/repositories, widget tests for new screens, EN+HI strings, empty/loading/error states, offline behavior verified, no analyzer warnings.

---

*End of blueprint. Next step when ready to build: Phase 0 scaffold (`flutter create` + flavors + Firebase projects).*
