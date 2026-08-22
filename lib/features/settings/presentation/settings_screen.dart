import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/settings/application/preferences_providers.dart';

/// Settings hub: navigation to appearance + inline behavior toggles.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesProvider);
    final notifier = ref.read(preferencesProvider.notifier);
    final user = ref.watch(authStateProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          if (user != null)
            ListTile(
              leading: CircleAvatar(
                foregroundImage: user.photoUrl != null
                    ? NetworkImage(user.photoUrl!)
                    : null,
                child: user.photoUrl == null ? const Icon(Icons.person) : null,
              ),
              title: Text(user.displayName),
              subtitle: Text(user.email),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/profile'),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: const Text('Appearance'),
            subtitle: const Text('Theme, colors, grid and cards'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/appearance'),
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Security'),
            subtitle: const Text('PIN and biometric app lock'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/security'),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_sync_outlined),
            title: const Text('Backup & restore'),
            subtitle: const Text('Export or import your Speed Dial as JSON'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/backup'),
          ),
          ListTile(
            leading: const Icon(Icons.verified_user_outlined),
            title: const Text('Permissions'),
            subtitle: const Text('Contacts access status'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/permissions'),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text('Calling',
                style: Theme.of(context).textTheme.titleSmall),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.call_outlined),
            title: const Text('Confirm before calling'),
            subtitle: const Text('Ask before opening the dialer'),
            value: prefs.confirmBeforeCall,
            onChanged: (value) =>
                notifier.update((p) => p.copyWith(confirmBeforeCall: value)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text('Feedback',
                style: Theme.of(context).textTheme.titleSmall),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.vibration),
            title: const Text('Haptic feedback'),
            value: prefs.haptics,
            onChanged: (value) =>
                notifier.update((p) => p.copyWith(haptics: value)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.animation),
            title: const Text('Animations'),
            value: prefs.animations,
            onChanged: (value) =>
                notifier.update((p) => p.copyWith(animations: value)),
          ),
          const Divider(),
          const AboutListTile(
            icon: Icon(Icons.info_outline),
            applicationName: 'Speed Dial',
            applicationVersion: '0.1.0',
            aboutBoxChildren: [
              Text('One tap to reach the people who matter. '
                  'Only contacts you add are synced — your device contact '
                  'list never leaves your phone.'),
            ],
          ),
        ],
      ),
    );
  }
}
