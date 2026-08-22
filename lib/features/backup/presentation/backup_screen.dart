import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/backup/application/backup_controller.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & restore')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              enabled: !_busy,
              leading: const Icon(Icons.upload_file_outlined),
              title: const Text('Export as JSON'),
              subtitle: const Text(
                  'Share a file with your Speed Dial contacts, order and settings'),
              onTap: _export,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              enabled: !_busy,
              leading: const Icon(Icons.download_outlined),
              title: const Text('Import from JSON'),
              subtitle: const Text('Restore contacts from an exported file'),
              onTap: _import,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Cloud backup is automatic: your Speed Dial is stored in your '
            'account and restored whenever you sign in on any device. '
            'JSON export is an extra, offline copy — keep it somewhere safe, '
            'it contains names and phone numbers.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      await ref.read(backupControllerProvider).export();
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final data = await ref.read(backupControllerProvider).pickAndParse();
      if (data == null || !mounted) return;

      final replace = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          final exported = data.exportedAt == null
              ? ''
              : '\nExported ${DateFormat.yMMMd().format(data.exportedAt!.toLocal())}.';
          return AlertDialog(
            title: const Text('Import backup?'),
            content: Text(
                '${data.contacts.length} contact${data.contacts.length == 1 ? '' : 's'} found.$exported\n\n'
                'Merge keeps what you have and adds the file\'s contacts. '
                'Replace makes your Speed Dial match the file exactly.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Merge'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Replace'),
              ),
            ],
          );
        },
      );
      if (replace == null || !mounted) return;

      await ref
          .read(backupControllerProvider)
          .apply(data, replace: replace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Imported ${data.contacts.length} contacts')));
      }
    } catch (e) {
      if (mounted) showErrorSnackBar(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
