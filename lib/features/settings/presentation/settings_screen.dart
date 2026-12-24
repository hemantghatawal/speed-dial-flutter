import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/features/settings/presentation/appearance_section.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
            leading: const Icon(Icons.cloud_sync_outlined),
            title: const Text('Backup & restore'),
            subtitle: const Text(
              'Contacts, photos, order and appearance in the cloud',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/backup'),
          ),
          const Divider(),
          const AppearanceSection(),
          const Divider(),
          const AboutListTile(
            icon: Icon(Icons.info_outline),
            applicationName: 'Shighra Sampark - Speed Dial',
            applicationIcon: Image(
              image: AssetImage('assets/brand/logo.png'),
              width: 48,
              height: 48,
            ),
            applicationVersion: '1.0.0',
            aboutBoxChildren: [
              Text(
                'One tap to reach the people who matter. '
                'Only contacts you add are synced — your device contact '
                'list never leaves your phone.',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
