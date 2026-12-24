import 'package:flutter/material.dart';
import 'package:speed_dial/features/contacts/application/contact_picker_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/core/widgets/empty_state.dart';
import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/calling/presentation/call_helpers.dart';
import 'package:speed_dial/features/settings/application/preferences_providers.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_actions.dart';
import 'package:speed_dial/features/speed_dial/presentation/draggable_contact.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_actions_sheet.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_card.dart';
import 'package:speed_dial/features/sync/application/connectivity_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesProvider);
    final contacts = ref.watch(orderedContactsProvider);
    final offline = ref.watch(isOfflineProvider).value ?? false;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        scrolledUnderElevation: 0,
        titleSpacing: 16,
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Shighra Sampark',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, left: 4),
            child: Tooltip(
              message: 'Add contact',
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: () => context.push('/contacts/pick'),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Add'),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(speedDialContactsProvider);
          ref.invalidate(contactOrderProvider);
          ref.invalidate(deviceContactsProvider);
          await ref.read(speedDialContactsProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (offline) const SliverToBoxAdapter(child: _OfflineBanner()),
            contacts.when(
              loading: () => const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => SliverFillRemaining(
                child: ErrorView(
                  error: error,
                  onRetry: () => ref.invalidate(speedDialContactsProvider),
                ),
              ),
              data: (list) => _buildContacts(context, ref, list, prefs),
            ),
            const SliverSafeArea(
              top: false,
              sliver: SliverToBoxAdapter(child: SizedBox(height: 16)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContacts(
    BuildContext context,
    WidgetRef ref,
    List<SpeedDialContact> list,
    UserPreferences prefs,
  ) {
    if (list.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyState(
          icon: Icons.dialpad_rounded,
          title: 'Add your first contact',
          message: 'Add the people you call most and reach them in one tap.',
          actionLabel: 'Add contact',
          onAction: () => context.push('/contacts/pick'),
        ),
      );
    }

    void onTap(SpeedDialContact contact) => performCall(context, ref, contact);
    void onLongPress(SpeedDialContact contact) =>
        showContactActionsSheet(context, ref, contact);

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      sliver: SliverGrid(
        key: ValueKey(prefs.columns),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: prefs.columns,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: ContactCard.aspectRatio(prefs),
        ),
        delegate: SliverChildBuilderDelegate((_, index) {
          final contact = list[index];
          return DraggableContact(
            key: ValueKey(contact.id),
            id: contact.id,
            onOptions: () => onLongPress(contact),
            onMove: (from, to) async {
              try {
                await ref.read(speedDialActionsProvider).move(from, to);
              } catch (error) {
                if (context.mounted) showErrorSnackBar(context, error);
              }
            },
            child: ContactCard(
              contact: contact,
              prefs: prefs,
              onTap: () => onTap(contact),
            ),
          );
        }, childCount: list.length),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.tertiaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 18, color: scheme.onTertiaryContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Offline — changes will sync when you reconnect',
              style: TextStyle(color: scheme.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
