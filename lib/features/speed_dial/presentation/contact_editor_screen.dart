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
  SpeedDialContact? _contact;
  bool _picking = false;
  bool _saving = false;

  bool get _isNew => widget.contactId == null;

  @override
  void initState() {
    super.initState();
    _contact = widget.draft ?? ref.read(contactByIdProvider(widget.contactId!));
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
        title: Text(_isNew ? 'Add to Speed Dial' : 'Photo & removal'),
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
          Center(child: SpeedDialAvatar(contact: contact, radius: 64)),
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
              contact.shownName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Center(child: Text(contact.preferredPhone.number)),
          const SizedBox(height: 24),
          if (!_isNew)
            Center(
              child: TextButton.icon(
                onPressed: _saving || _picking ? null : _remove,
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove from Speed Dial'),
              ),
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

  Future<void> _remove() async {
    final contact = _contact!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Remove ${contact.shownName} from Speed Dial?'),
        content: const Text(
          'Your phone contact will stay in your address book.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final latest = ref.read(contactByIdProvider(contact.id));
    if (latest == null) return context.pop();
    setState(() => _saving = true);
    final actions = ref.read(speedDialActionsProvider);
    try {
      final (removed, position) = await actions.delete(latest);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      context.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text('${removed.shownName} removed'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => actions.restore(removed, position),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showErrorSnackBar(context, e);
      }
    }
  }

  Future<void> _save() async {
    final contact = _contact!;
    setState(() => _saving = true);
    try {
      final actions = ref.read(speedDialActionsProvider);
      if (_isNew) {
        await actions.add(contact);
      } else {
        final latest = ref.read(contactByIdProvider(contact.id));
        if (latest == null) throw StateError('Contact no longer exists');
        await actions.update(
          latest.copyWith(customPhoto: () => contact.customPhoto),
        );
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
