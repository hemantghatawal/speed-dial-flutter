import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/core/widgets/contact_avatar.dart';
import 'package:speed_dial/core/widgets/empty_state.dart';
import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/contacts/application/contact_picker_providers.dart';
import 'package:speed_dial/features/contacts/domain/device_contact.dart';
import 'package:speed_dial/features/permissions/application/permission_providers.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

/// Picks a device contact to add. Handles the whole contacts-permission flow
/// inline: rationale → request → permanently-denied → app settings.
class ContactPickerScreen extends ConsumerStatefulWidget {
  const ContactPickerScreen({super.key});

  @override
  ConsumerState<ContactPickerScreen> createState() =>
      _ContactPickerScreenState();
}

class _ContactPickerScreenState extends ConsumerState<ContactPickerScreen>
    with WidgetsBindingObserver {
  String _query = '';

  @override
  void initState() {
    super.initState();
    // Re-check permission when the user comes back from system settings.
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
    final permission = ref.watch(contactsPermissionProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Add to Speed Dial')),
      body: permission.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(
          error: e,
          onRetry: () => ref.invalidate(contactsPermissionProvider),
        ),
        data: (status) => switch (status) {
          ContactsPermission.granted => _buildPicker(),
          ContactsPermission.denied => _PermissionRationale(
            onRequest: () =>
                ref.read(contactsPermissionProvider.notifier).request(),
          ),
          ContactsPermission.permanentlyDenied =>
            _PermissionRationale.permanentlyDenied(
              onOpenSettings: () =>
                  ref.read(contactsPermissionProvider.notifier).openSettings(),
            ),
        },
      ),
    );
  }

  Widget _buildPicker() {
    final contactsAsync = ref.watch(deviceContactsProvider);
    // Numbers already on the speed dial, to badge duplicates.
    final existingNumbers = <String>{
      for (final c
          in ref.watch(speedDialContactsProvider).value ?? <SpeedDialContact>[])
        ...c.phoneNumbers.map((p) => p.normalized),
    };
    final phones = ref.watch(phoneNumberServiceProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            autofocus: false,
            decoration: const InputDecoration(
              hintText: 'Search contacts',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => setState(() => _query = value.trim()),
          ),
        ),
        Expanded(
          child: contactsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => ErrorView(
              error: e,
              onRetry: () => ref.invalidate(deviceContactsProvider),
            ),
            data: (contacts) {
              final query = _query.toLowerCase();
              final digits = phones.digitsOnly(query);
              final filtered = query.isEmpty
                  ? contacts
                  : contacts
                        .where(
                          (c) =>
                              c.displayName.toLowerCase().contains(query) ||
                              (digits.isNotEmpty &&
                                  c.phones.any(
                                    (p) => phones
                                        .digitsOnly(p.number)
                                        .contains(digits),
                                  )),
                        )
                        .toList();
              if (filtered.isEmpty) {
                return const EmptyState(
                  icon: Icons.person_search,
                  title: 'No contacts found',
                  message: 'Try a different name or number.',
                );
              }
              return ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final contact = filtered[index];
                  final alreadyAdded = contact.phones.any(
                    (p) => existingNumbers.contains(phones.normalize(p.number)),
                  );
                  return ListTile(
                    leading: ContactAvatar(
                      displayName: contact.displayName,
                      photo: contact.thumbnail,
                      radius: 22,
                    ),
                    title: Text(contact.displayName),
                    subtitle: Text(
                      contact.phones.length == 1
                          ? contact.phones.first.number
                          : '${contact.phones.length} numbers',
                    ),
                    trailing: alreadyAdded
                        ? Chip(
                            label: const Text('Added'),
                            visualDensity: VisualDensity.compact,
                            side: BorderSide.none,
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.secondaryContainer,
                          )
                        : null,
                    onTap: () => _select(contact),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _select(DeviceContact contact) async {
    final phones = ref.read(phoneNumberServiceProvider);
    DevicePhone? chosen = contact.phones.first;
    if (contact.phones.length > 1) {
      chosen = await showModalBottomSheet<DevicePhone>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Which number for ${contact.displayName}?',
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
              ),
              for (final phone in contact.phones)
                ListTile(
                  leading: const Icon(Icons.phone_outlined),
                  title: Text(phone.number),
                  subtitle: Text(phone.label),
                  onTap: () => Navigator.pop(sheetContext, phone),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
      if (chosen == null) return;
    }

    final draft = SpeedDialContact(
      id: '',
      displayName: contact.displayName,
      phoneNumbers: [
        for (final phone in contact.phones)
          ContactPhone(
            label: phone.label,
            number: phone.number,
            normalized: phones.normalize(phone.number),
          ),
      ],
      preferredNumber: phones.normalize(chosen.number),
    );
    if (mounted) {
      // Replace the picker with the editor so saving lands back on Home.
      context.pushReplacement('/speed-dial/new', extra: draft);
    }
  }
}

class _PermissionRationale extends StatelessWidget {
  const _PermissionRationale({required this.onRequest}) : onOpenSettings = null;

  const _PermissionRationale.permanentlyDenied({
    required VoidCallback this.onOpenSettings,
  }) : onRequest = null;

  final VoidCallback? onRequest;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final permanentlyDenied = onOpenSettings != null;
    return EmptyState(
      icon: Icons.contacts_outlined,
      title: 'Contacts access needed',
      message: permanentlyDenied
          ? 'Contacts permission is turned off for Speed Dial. Enable it in '
                'system settings to pick contacts. Your contact list is only '
                'read on this device — it is never uploaded.'
          : 'Speed Dial reads your contacts so you can pick the people you '
                'call most. Your contact list is only read on this device — '
                'it is never uploaded.',
      actionLabel: permanentlyDenied ? 'Open settings' : 'Allow access',
      onAction: permanentlyDenied ? onOpenSettings : onRequest,
    );
  }
}
