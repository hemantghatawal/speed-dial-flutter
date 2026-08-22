import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/features/permissions/application/permission_providers.dart';

/// Shows each permission the app uses, its current state, and a fix action.
class PermissionsStatusScreen extends ConsumerStatefulWidget {
  const PermissionsStatusScreen({super.key});

  @override
  ConsumerState<PermissionsStatusScreen> createState() =>
      _PermissionsStatusScreenState();
}

class _PermissionsStatusScreenState
    extends ConsumerState<PermissionsStatusScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(contactsPermissionProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final contacts = ref.watch(contactsPermissionProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Permissions')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(
                Icons.contacts_outlined,
                color: contacts.value == ContactsPermission.granted
                    ? scheme.primary
                    : scheme.error,
              ),
              title: const Text('Contacts'),
              subtitle: Text(switch (contacts.value) {
                ContactsPermission.granted =>
                  'Granted — you can pick contacts to add',
                ContactsPermission.permanentlyDenied =>
                  'Blocked — enable it in system settings',
                _ => 'Not granted — needed only to pick contacts',
              }),
              trailing: switch (contacts.value) {
                ContactsPermission.granted => const Icon(Icons.check_circle,
                    color: Colors.green),
                ContactsPermission.permanentlyDenied => TextButton(
                    onPressed: () => ref
                        .read(contactsPermissionProvider.notifier)
                        .openSettings(),
                    child: const Text('Settings'),
                  ),
                _ => TextButton(
                    onPressed: () =>
                        ref.read(contactsPermissionProvider.notifier).request(),
                    child: const Text('Allow'),
                  ),
              },
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(Icons.call_outlined, color: scheme.primary),
              title: const Text('Phone'),
              subtitle: const Text(
                  'Not required — Speed Dial opens your dialer with the '
                  'number ready, so it never needs direct phone access.'),
              trailing: const Icon(Icons.check_circle, color: Colors.green),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Privacy: your contact list is read on this device only when you '
            'pick a contact. It is never uploaded — only the entries you '
            'explicitly add to Speed Dial are synced to your account.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
