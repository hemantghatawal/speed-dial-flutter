import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/app/presentation/setup_screen.dart';
import 'package:speed_dial/app/presentation/splash_screen.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/auth/presentation/profile_screen.dart';
import 'package:speed_dial/features/auth/presentation/sign_in_screen.dart';
import 'package:speed_dial/features/contacts/presentation/contact_picker_screen.dart';
import 'package:speed_dial/features/backup/presentation/backup_screen.dart';
import 'package:speed_dial/features/settings/presentation/appearance_settings_screen.dart';
import 'package:speed_dial/features/settings/presentation/settings_screen.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_details_screen.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_editor_screen.dart';
import 'package:speed_dial/features/speed_dial/presentation/home_screen.dart';
import 'package:speed_dial/features/speed_dial/presentation/reorder_screen.dart';
import 'package:speed_dial/core/config/firebase_status.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  // Bump a listenable whenever auth changes so redirects re-evaluate.
  final refresh = ValueNotifier(0);
  ref
    ..onDispose(refresh.dispose)
    ..listen(authStateProvider, (_, _) => refresh.value++);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      if (!ref.read(firebaseReadyProvider)) {
        return state.matchedLocation == '/setup' ? null : '/setup';
      }
      final location = state.matchedLocation;
      final auth = ref.read(authStateProvider);
      if (auth.isLoading && !auth.hasValue) {
        return location == '/splash' ? null : '/splash';
      }
      final signedIn = auth.value != null;
      if (!signedIn) {
        return location == '/sign-in' ? null : '/sign-in';
      }
      if (location == '/sign-in' || location == '/splash') return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/setup', builder: (_, _) => const SetupScreen()),
      GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
      GoRoute(
        path: '/contacts/pick',
        builder: (_, _) => const ContactPickerScreen(),
      ),
      GoRoute(
        path: '/speed-dial/new',
        builder: (_, state) =>
            ContactEditorScreen(draft: state.extra as SpeedDialContact?),
      ),
      GoRoute(
        path: '/speed-dial/reorder',
        builder: (_, _) => const ReorderScreen(),
      ),
      GoRoute(
        path: '/speed-dial/edit/:id',
        builder: (_, state) =>
            ContactEditorScreen(contactId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/speed-dial/:id',
        builder: (_, state) =>
            ContactDetailsScreen(contactId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      GoRoute(
        path: '/settings/appearance',
        builder: (_, _) => const AppearanceSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/backup',
        builder: (_, _) => const BackupScreen(),
      ),
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
    ],
  );
});
