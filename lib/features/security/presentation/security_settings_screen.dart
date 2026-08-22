import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/features/security/application/app_lock_controller.dart';
import 'package:speed_dial/features/security/presentation/pin_pad.dart';

class SecuritySettingsScreen extends ConsumerWidget {
  const SecuritySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = ref.watch(appLockProvider);
    final biometricsAvailable =
        ref.watch(biometricsAvailableProvider).value ?? false;
    final notifier = ref.read(appLockProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Security')),
      body: ListView(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.pin_outlined),
            title: const Text('App lock'),
            subtitle: const Text('Require a PIN when opening the app'),
            value: lock.enabled,
            onChanged: (value) async {
              if (value) {
                context.push('/settings/security/pin-setup');
              } else {
                final pin = await _askPin(context, 'Enter PIN to turn off');
                if (pin != null && !await notifier.disable(pin)) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Wrong PIN')));
                  }
                }
              }
            },
          ),
          if (lock.enabled) ...[
            SwitchListTile(
              secondary: const Icon(Icons.fingerprint),
              title: const Text('Biometric unlock'),
              subtitle: Text(biometricsAvailable
                  ? 'Fingerprint or face unlock'
                  : 'Not available on this device'),
              value: lock.biometricEnabled,
              onChanged: biometricsAvailable ? notifier.setBiometric : null,
            ),
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('Lock after leaving the app'),
              trailing: DropdownButton<int>(
                value: lock.timeoutSeconds,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Immediately')),
                  DropdownMenuItem(value: 60, child: Text('1 minute')),
                  DropdownMenuItem(value: 300, child: Text('5 minutes')),
                  DropdownMenuItem(value: 1800, child: Text('30 minutes')),
                ],
                onChanged: (value) {
                  if (value != null) notifier.setTimeout(value);
                },
              ),
            ),
            ListTile(
              leading: const Icon(Icons.password),
              title: const Text('Change PIN'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final pin = await _askPin(context, 'Enter current PIN');
                if (pin == null || !context.mounted) return;
                if (await ref.read(pinRepositoryProvider).verify(pin)) {
                  if (context.mounted) {
                    context.push('/settings/security/pin-setup', extra: pin);
                  }
                } else if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Wrong PIN')));
                }
              },
            ),
          ],
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Your PIN is stored only on this device, protected by the '
              'system keystore. Signing out removes it.',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Future<String?> _askPin(BuildContext context, String title) {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          autofocus: true,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: kPinLength,
          onChanged: (v) => value = v,
          onSubmitted: (v) => Navigator.pop(dialogContext, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, value),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
