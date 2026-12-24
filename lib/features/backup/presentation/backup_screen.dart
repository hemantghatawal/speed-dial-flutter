import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/backup/application/backup_controller.dart';
import 'package:speed_dial/features/sync/application/connectivity_provider.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;

  String _counts(int contacts, int photos) =>
      "$contacts ${contacts == 1 ? 'contact' : 'contacts'} · $photos ${photos == 1 ? 'photo' : 'photos'}";

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(backupStatusProvider);
    final online = !(ref.watch(isOfflineProvider).value ?? false);
    final email = ref.watch(authStateProvider).value?.email;
    final enabled = online && !_busy && status.hasValue && !status.hasError;
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & restore')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.cloud_outlined,
                    size: 36,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Cloud backup',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (email != null) Text(email),
                  const Divider(height: 32),
                  status.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => TextButton(
                      onPressed: () => ref.invalidate(backupStatusProvider),
                      child: const Text('Could not load backup. Retry'),
                    ),
                    data: (value) {
                      if (value == null) return const Text('No backup yet');
                      final date = value.savedAt;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            date == null
                                ? 'Saving…'
                                : 'Last backup · ${DateFormat.yMMMd().add_jm().format(date.toLocal())}',
                          ),
                          Text(_counts(value.contacts, value.photos)),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Save your Shighra Sampark contacts, available profile photos, grid order and appearance. Your other phone contacts stay on this device.',
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: enabled ? () => _run(false) : null,
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('Back up now'),
          ),
          OutlinedButton.icon(
            onPressed: enabled && status.value != null
                ? () => _run(true)
                : null,
            icon: const Icon(Icons.restore),
            label: const Text('Restore from cloud'),
          ),
          if (!online)
            const Text('Connect to the internet to back up or restore.'),
          if (_busy) const LinearProgressIndicator(),
        ],
      ),
    );
  }

  Future<void> _run(bool restore) async {
    setState(() => _busy = true);
    try {
      final repo = ref.read(backupRepositoryProvider);
      final controller = ref.read(backupControllerProvider);
      final backup = await (restore ? repo.load() : controller.capture());
      if (!mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(restore ? 'Restore Shighra Sampark?' : 'Save cloud backup?'),
          content: Text(
            '${_counts(backup.contacts.length, backup.photoCount)}\n\n${restore ? "This replaces your current Shighra Sampark contacts, order and appearance on synced devices. Your phone address book stays unchanged." : "This replaces your previous backup. Only the selected Shighra Sampark entries and their available thumbnails are uploaded with your settings."}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(restore ? 'Restore' : 'Back up'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      await controller.commit(repo, backup, restore: restore);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              restore ? 'Shighra Sampark restored' : 'Cloud backup saved',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
