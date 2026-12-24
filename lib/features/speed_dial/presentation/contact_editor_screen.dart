import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/features/speed_dial/presentation/speed_dial_avatar.dart';
import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_actions.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/contact_label.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_label_style.dart';

/// Creates or edits a speed dial entry: preferred number, nickname, labels,
/// notes, favorite. [draft] (with empty id) = create mode; [contactId] = edit.
class ContactEditorScreen extends ConsumerStatefulWidget {
  const ContactEditorScreen({super.key, this.draft, this.contactId})
    : assert(
        draft != null || contactId != null,
        'Editor needs a draft or an existing contact id',
      );

  final SpeedDialContact? draft;
  final String? contactId;

  @override
  ConsumerState<ContactEditorScreen> createState() =>
      _ContactEditorScreenState();
}

class _ContactEditorScreenState extends ConsumerState<ContactEditorScreen> {
  late final TextEditingController _nickname;
  late final TextEditingController _notes;
  SpeedDialContact? _contact;
  bool _saving = false;

  bool get _isNew => widget.contactId == null;

  @override
  void initState() {
    super.initState();
    _contact = widget.draft ?? ref.read(contactByIdProvider(widget.contactId!));
    _nickname = TextEditingController(text: _contact?.nickname ?? '');
    _notes = TextEditingController(text: _contact?.notes ?? '');
  }

  @override
  void dispose() {
    _nickname.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final contact = _contact;
    if (contact == null) {
      // Edited contact was deleted from another device meanwhile.
      return Scaffold(
        appBar: AppBar(),
        body: const ErrorView(error: 'Contact no longer exists'),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'Add to Speed Dial' : 'Edit contact'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: SpeedDialAvatar(contact: contact, radius: 40)),
          const SizedBox(height: 8),
          Center(
            child: Text(
              contact.displayName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 24),
          Text('Number to call', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          for (final phone in contact.phoneNumbers)
            RadioListTile<String>(
              value: phone.normalized,
              // ignore: deprecated_member_use
              groupValue: contact.preferredNumber,
              // ignore: deprecated_member_use
              onChanged: (value) => setState(
                () => _contact = contact.copyWith(preferredNumber: value),
              ),
              title: Text(phone.number),
              subtitle: Text(phone.label),
            ),
          const SizedBox(height: 16),
          TextField(
            controller: _nickname,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nickname (shown on the card)',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 16),
          Text('Labels', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final label in ContactLabel.values)
                FilterChip(
                  label: Text(label.displayName),
                  avatar: Icon(label.icon, size: 18),
                  selected: contact.labels.contains(label),
                  onSelected: (_) {
                    final labels = {...contact.labels};
                    labels.contains(label)
                        ? labels.remove(label)
                        : labels.add(label);
                    setState(() => _contact = contact.copyWith(labels: labels));
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _notes,
            maxLines: 3,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Notes',
              prefixIcon: Icon(Icons.notes_outlined),
            ),
          ),
          SwitchListTile(
            title: const Text('Favorite'),
            secondary: const Icon(Icons.star_border_rounded),
            value: contact.isFavorite,
            onChanged: (value) =>
                setState(() => _contact = contact.copyWith(isFavorite: value)),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final contact = _contact!;
    setState(() => _saving = true);
    final nickname = _nickname.text.trim();
    final notes = _notes.text.trim();
    // Built explicitly (not copyWith) so emptied nickname/notes clear to null.
    final toSave = SpeedDialContact(
      id: contact.id,
      displayName: contact.displayName,
      phoneNumbers: contact.phoneNumbers,
      preferredNumber: contact.preferredNumber,
      nickname: nickname.isEmpty ? null : nickname,
      labels: contact.labels,
      notes: notes.isEmpty ? null : notes,
      isFavorite: contact.isFavorite,
    );
    try {
      final actions = ref.read(speedDialActionsProvider);
      if (_isNew) {
        await actions.add(toSave);
      } else {
        await actions.update(toSave);
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showErrorSnackBar(context, e);
      }
    }
  }
}
