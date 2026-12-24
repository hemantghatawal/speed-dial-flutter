import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/features/speed_dial/presentation/contact_editor_screen.dart';
import 'package:speed_dial/features/speed_dial/presentation/speed_dial_avatar.dart';
import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/calling/presentation/call_helpers.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_actions.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

/// Contact actions shown after holding a card without dragging it.
Future<void> showContactActionsSheet(
  BuildContext context,
  WidgetRef ref,
  SpeedDialContact contact,
) {
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        children: [
          ListTile(
            leading: SpeedDialAvatar(contact: contact, radius: 20),
            title: Text(contact.shownName),
            subtitle: Text(contact.preferredPhone.number),
          ),
          const Divider(height: 1),
          Consumer(
            builder: (_, sheetRef, _) => ListTile(
              leading: const Icon(Icons.add_photo_alternate_outlined),
              title: Text(
                contactPortrait(sheetRef, contact) == null
                    ? 'Add photo'
                    : 'Change photo',
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                context.push(
                  '/speed-dial/edit/${contact.id}',
                  extra: ContactEditorIntent.pickPhoto,
                );
              },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.call),
            title: const Text('Call'),
            onTap: () {
              Navigator.pop(sheetContext);
              performCall(context, ref, contact);
            },
          ),
          ListTile(
            leading: const Icon(Icons.sms_outlined),
            title: const Text('Message'),
            onTap: () {
              Navigator.pop(sheetContext);
              performSms(context, ref, contact);
            },
          ),
          ListTile(
            leading: const Icon(Icons.chat_outlined),
            title: const Text('WhatsApp'),
            onTap: () {
              Navigator.pop(sheetContext);
              performWhatsApp(context, ref, contact);
            },
          ),
          ListTile(
            leading: Icon(
              contact.isFavorite
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
            ),
            title: Text(
              contact.isFavorite ? 'Remove favorite' : 'Add to favorites',
            ),
            onTap: () {
              Navigator.pop(sheetContext);
              ref.read(speedDialActionsProvider).toggleFavorite(contact);
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Details'),
            onTap: () {
              Navigator.pop(sheetContext);
              context.push('/speed-dial/${contact.id}');
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Edit'),
            onTap: () {
              Navigator.pop(sheetContext);
              context.push('/speed-dial/edit/${contact.id}');
            },
          ),
          ListTile(
            leading: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(
              'Remove from Speed Dial',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            onTap: () {
              Navigator.pop(sheetContext);
              deleteWithUndo(context, ref, contact);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

/// Optimistic delete with a 5-second undo window.
Future<void> deleteWithUndo(
  BuildContext context,
  WidgetRef ref,
  SpeedDialContact contact,
) async {
  final actions = ref.read(speedDialActionsProvider);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final (removed, position) = await actions.delete(contact);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${removed.shownName} removed'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => actions.restore(removed, position),
          ),
        ),
      );
  } catch (e) {
    if (context.mounted) showErrorSnackBar(context, e);
  }
}
