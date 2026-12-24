import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/features/speed_dial/presentation/speed_dial_avatar.dart';
import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_actions.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

import 'package:speed_dial/features/speed_dial/data/contact_photo_picker.dart';

final contactPhotoPickerProvider = Provider((ref) => pickContactPhoto);

enum ContactEditorIntent { pickPhoto }

/// Creates or edits a speed dial entry: preferred number, nickname,
/// notes, favorite. [draft] (with empty id) = create mode; [contactId] = edit.
class ContactEditorScreen extends ConsumerStatefulWidget {
  const ContactEditorScreen({
    super.key,
    this.draft,
    this.contactId,
    this.pickPhotoOnOpen = false,
  }) : assert(
         draft != null || contactId != null,
         'Editor needs a draft or an existing contact id',
       );

  final SpeedDialContact? draft;
  final String? contactId;
  final bool pickPhotoOnOpen;

  @override
  ConsumerState<ContactEditorScreen> createState() =>
      _ContactEditorScreenState();
}

class _ContactEditorScreenState extends ConsumerState<ContactEditorScreen> {
  late final TextEditingController _nickname;
  late final TextEditingController _notes;
  SpeedDialContact? _contact;
  bool _picking = false;
  bool _saving = false;

  bool get _isNew => widget.contactId == null;

  @override
  void initState() {
    super.initState();
    _contact = widget.draft ?? ref.read(contactByIdProvider(widget.contactId!));
    _nickname = TextEditingController(text: _contact?.nickname ?? '');
    _notes = TextEditingController(text: _contact?.notes ?? '');
    if (widget.pickPhotoOnOpen && _contact != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) _pickPhoto();
      });
    }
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
            onPressed: _saving || _picking ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: SpeedDialAvatar(contact: contact, radius: 40)),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _saving || _picking ? null : _pickPhoto,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  contactPortrait(ref, contact) == null
                      ? 'Add photo'
                      : 'Change photo',
                ),
              ),
              if (contact.customPhoto != null)
                TextButton(
                  onPressed: _saving || _picking
                      ? null
                      : () => setState(
                          () => _contact = contact.copyWith(
                            customPhoto: () => null,
                          ),
                        ),
                  child: const Text('Remove photo'),
                ),
            ],
          ),
          if (contact.customPhoto != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'This photo syncs with your Speed Dial account. Your phone contact stays unchanged.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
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

  Future<void> _pickPhoto() async {
    setState(() => _picking = true);
    try {
      final bytes = await ref.read(contactPhotoPickerProvider)();
      if (mounted && bytes != null) {
        setState(() => _contact = _contact!.copyWith(customPhoto: () => bytes));
      }
    } catch (_) {
      if (mounted) {
        showErrorSnackBar(
          context,
          'Could not open this photo. Try another JPEG or PNG.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    final contact = _contact!;
    setState(() => _saving = true);
    final nickname = _nickname.text.trim();
    final notes = _notes.text.trim();
    // Built explicitly (not copyWith) so emptied nickname/notes clear to null.
    final toSave = SpeedDialContact(
      id: contact.id,
      customPhoto: contact.customPhoto,
      restoredPhoto: contact.restoredPhoto,
      createdAt: contact.createdAt,
      displayName: contact.displayName,
      phoneNumbers: contact.phoneNumbers,
      preferredNumber: contact.preferredNumber,
      nickname: nickname.isEmpty ? null : nickname,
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
