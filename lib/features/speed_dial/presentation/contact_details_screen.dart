import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:speed_dial/core/widgets/contact_avatar.dart';
import 'package:speed_dial/core/widgets/empty_state.dart';
import 'package:speed_dial/features/calling/presentation/call_helpers.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_actions_sheet.dart';

class ContactDetailsScreen extends ConsumerWidget {
  const ContactDetailsScreen({super.key, required this.contactId});

  final String contactId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contact = ref.watch(contactByIdProvider(contactId));
    final theme = Theme.of(context);

    if (contact == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Contact not found',
          message: 'This contact was removed from your Speed Dial.',
        ),
      );
    }

    final dateFormat = DateFormat.yMMMd().add_jm();

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/speed-dial/edit/$contactId'),
          ),
          IconButton(
            tooltip: 'Remove',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              context.pop();
              await deleteWithUndo(context, ref, contact);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ContactAvatar(displayName: contact.shownName, radius: 48),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(contact.shownName,
                style: theme.textTheme.headlineSmall),
          ),
          if (contact.nickname != null)
            Center(
              child: Text(
                contact.displayName,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          if (contact.labels.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final label in contact.labels)
                  Chip(
                    avatar: Icon(label.icon, size: 18, color: label.color),
                    label: Text(label.displayName),
                    side: BorderSide.none,
                    backgroundColor: label.color.withValues(alpha: 0.15),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filled(
                tooltip: 'Call',
                iconSize: 28,
                onPressed: () => performCall(context, ref, contact),
                icon: const Icon(Icons.call),
              ),
              const SizedBox(width: 16),
              IconButton.filledTonal(
                tooltip: 'Message',
                iconSize: 28,
                onPressed: () => performSms(context, ref, contact),
                icon: const Icon(Icons.sms_outlined),
              ),
              const SizedBox(width: 16),
              IconButton.filledTonal(
                tooltip: 'WhatsApp',
                iconSize: 28,
                onPressed: () => performWhatsApp(context, ref, contact),
                icon: const Icon(Icons.chat_outlined),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                for (final phone in contact.phoneNumbers)
                  ListTile(
                    leading: Icon(
                      phone.normalized == contact.preferredNumber
                          ? Icons.phone
                          : Icons.phone_outlined,
                    ),
                    title: Text(phone.number),
                    subtitle: Text(
                      phone.normalized == contact.preferredNumber
                          ? '${phone.label} · speed dial number'
                          : phone.label,
                    ),
                    onTap: () =>
                        performCall(context, ref, contact, number: phone.number),
                  ),
              ],
            ),
          ),
          if (contact.notes != null && contact.notes!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: const Icon(Icons.notes_outlined),
                title: Text(contact.notes!),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.call_made),
                  title: const Text('Times called'),
                  trailing: Text('${contact.callCount}',
                      style: theme.textTheme.titleMedium),
                ),
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: const Text('Last called'),
                  trailing: Text(
                    contact.lastCalledAt == null
                        ? 'Never'
                        : dateFormat.format(contact.lastCalledAt!),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
