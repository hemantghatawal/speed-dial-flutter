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
        toolbarHeight: 66,
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Speed Dial',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
        ),

        actions: [
          if ((contacts.value?.length ?? 0) > 1)
            IconButton(
              tooltip: 'Reorder',
              icon: const Icon(Icons.swap_vert_rounded),
              onPressed: () => context.push('/speed-dial/reorder'),
            ),
          IconButton(
            tooltip: 'Appearance',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () => context.push('/settings/appearance'),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, left: 4),
            child: IconButton.filled(
              tooltip: 'Add contact',
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xff00785c),
                foregroundColor: Colors.white,
              ),
              icon: const Icon(
                Icons.add_rounded,
                size: 26,
                color: Colors.white,
              ),
              onPressed: () => context.push('/contacts/pick'),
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
          title: 'Your Speed Dial is empty',
          message: 'Add the people you call most and reach them in one tap.',
          actionLabel: 'Add contact',
          onAction: () => context.push('/contacts/pick'),
        ),
      );
    }

    void onTap(SpeedDialContact contact) => performCall(context, ref, contact);
    void onLongPress(SpeedDialContact contact) =>
        showContactActionsSheet(context, ref, contact);

    if (prefs.layout == GridLayout.list) {
      return SliverList.separated(
        itemCount: list.length,
        separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
        itemBuilder: (context, index) => ContactListTile(
          contact: list[index],
          prefs: prefs,
          onTap: () => onTap(list[index]),
          onLongPress: () => onLongPress(list[index]),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      sliver: SliverGrid(
        key: ValueKey('grid-${prefs.columns}-${prefs.cardSize.name}'),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: prefs.columns,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: _aspectRatio(prefs),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => ContactCard(
            key: ValueKey(list[index].id),
            contact: list[index],
            prefs: prefs,
            onTap: () => onTap(list[index]),
            onLongPress: () => onLongPress(list[index]),
          ),
          childCount: list.length,
        ),
      ),
    );
  }

  double _aspectRatio(UserPreferences prefs) {
    var ratio = switch (prefs.cardSize) {
      CardSize.compact => 1.12,
      CardSize.regular => 0.97,
      CardSize.large => 0.85,
    };
    if (prefs.showNames) ratio -= 0.08;
    if (prefs.showNumbers) ratio -= 0.08;
    return ratio;
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      color: scheme.tertiaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
