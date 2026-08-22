import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/app/presentation/setup_screen.dart';
import 'package:speed_dial/app/presentation/splash_screen.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/auth/presentation/profile_screen.dart';
import 'package:speed_dial/features/auth/presentation/sign_in_screen.dart';
import 'package:speed_dial/features/contacts/presentation/contact_picker_screen.dart';
import 'package:speed_dial/features/history/presentation/history_screen.dart';
import 'package:speed_dial/features/backup/presentation/backup_screen.dart';
import 'package:speed_dial/features/permissions/presentation/permissions_status_screen.dart';
import 'package:speed_dial/features/security/application/app_lock_controller.dart';
import 'package:speed_dial/features/security/presentation/lock_screen.dart';
import 'package:speed_dial/features/security/presentation/pin_setup_screen.dart';
import 'package:speed_dial/features/security/presentation/security_settings_screen.dart';
import 'package:speed_dial/features/settings/presentation/appearance_settings_screen.dart';
import 'package:speed_dial/features/settings/presentation/settings_screen.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_details_screen.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_editor_screen.dart';
import 'package:speed_dial/features/speed_dial/presentation/home_screen.dart';
import 'package:speed_dial/features/speed_dial/presentation/reorder_screen.dart';
import 'package:speed_dial/firebase_options.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  // Bump a listenable whenever auth changes so redirects re-evaluate.
  final refresh = ValueNotifier(0);
  ref
    ..onDispose(refresh.dispose)
    ..listen(authStateProvider, (_, _) => refresh.value++)
    ..listen(appLockProvider, (_, _) => refresh.value++);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      if (!DefaultFirebaseOptions.isConfigured) {
        return state.matchedLocation == '/setup' ? null : '/setup';
      }
      final location = state.matchedLocation;
      // App lock gates everything, including the splash/auth flow.
      final lock = ref.read(appLockProvider);
      if (lock.enabled && lock.locked) {
        return location == '/lock' ? null : '/lock';
      }
      if (location == '/lock') return '/';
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
      GoRoute(path: '/lock', builder: (_, _) => const LockScreen()),
      // Full-screen flows pushed over the shell (no bottom bar).
      GoRoute(
        path: '/contacts/pick',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const ContactPickerScreen(),
      ),
      GoRoute(
        path: '/speed-dial/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            ContactEditorScreen(draft: state.extra as SpeedDialContact?),
      ),
      GoRoute(
        path: '/speed-dial/reorder',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const ReorderScreen(),
      ),
      GoRoute(
        path: '/speed-dial/edit/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            ContactEditorScreen(contactId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/speed-dial/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            ContactDetailsScreen(contactId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/profile',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/settings/appearance',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const AppearanceSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/permissions',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const PermissionsStatusScreen(),
      ),
      GoRoute(
        path: '/settings/security',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const SecuritySettingsScreen(),
      ),
      GoRoute(
        path: '/settings/security/pin-setup',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, state) =>
            PinSetupScreen(currentPin: state.extra as String?),
      ),
      GoRoute(
        path: '/settings/backup',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (_, _) => const BackupScreen(),
      ),
      // Main shell: Home · History · Settings.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _ShellScaffold(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/history', builder: (_, _) => const HistoryScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
          ]),
        ],
      ),
    ],
  );
});

/// Bottom navigation on phones, navigation rail on wide screens (tablets).
class _ShellScaffold extends StatelessWidget {
  const _ShellScaffold({required this.shell});

  final StatefulNavigationShell shell;

  static const _destinations = [
    (icon: Icons.dialpad_rounded, label: 'Speed Dial'),
    (icon: Icons.history, label: 'History'),
    (icon: Icons.settings_outlined, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: _select,
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final d in _destinations)
                  NavigationRailDestination(
                      icon: Icon(d.icon), label: Text(d.label)),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: shell),
          ],
        ),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: _select,
        destinations: [
          for (final d in _destinations)
            NavigationDestination(icon: Icon(d.icon), label: d.label),
        ],
      ),
    );
  }

  void _select(int index) => shell.goBranch(
        index,
        initialLocation: index == shell.currentIndex,
      );
}
