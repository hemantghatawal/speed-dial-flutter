import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/widgets/contact_avatar.dart';
import 'package:speed_dial/core/widgets/empty_state.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_actions.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

/// Drag-and-drop ordering. Owns a local copy of the list during the session
/// so dragging is instant; each drop persists via one debounced
/// ordering-doc write.
class ReorderScreen extends ConsumerStatefulWidget {
  const ReorderScreen({super.key});

  @override
  ConsumerState<ReorderScreen> createState() => _ReorderScreenState();
}

class _ReorderScreenState extends ConsumerState<ReorderScreen> {
  List<SpeedDialContact>? _working;

  @override
  Widget build(BuildContext context) {
    final contacts =
        _working ?? ref.watch(orderedContactsProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Reorder Speed Dial')),
      body: contacts.isEmpty
          ? const EmptyState(
              icon: Icons.swap_vert,
              title: 'Nothing to reorder',
              message: 'Add a few contacts first.',
            )
          : ReorderableListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: contacts.length,
              onReorder: (oldIndex, newIndex) {
                final list = [...contacts];
                if (newIndex > oldIndex) newIndex -= 1;
                final moved = list.removeAt(oldIndex);
                list.insert(newIndex, moved);
                setState(() => _working = list);
                ref
                    .read(speedDialActionsProvider)
                    .setOrder(list.map((c) => c.id).toList());
              },
              itemBuilder: (context, index) {
                final contact = contacts[index];
                return ListTile(
                  key: ValueKey(contact.id),
                  leading:
                      ContactAvatar(displayName: contact.shownName, radius: 20),
                  title: Text(contact.shownName),
                  subtitle: Text(contact.preferredPhone.number),
                  trailing: ReorderableDragStartListener(
                    index: index,
                    child: const Icon(Icons.drag_handle),
                  ),
                );
              },
            ),
    );
  }
}
