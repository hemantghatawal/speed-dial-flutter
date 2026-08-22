import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:speed_dial/core/widgets/empty_state.dart';
import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/auth/application/auth_providers.dart';
import 'package:speed_dial/features/calling/presentation/call_helpers.dart';
import 'package:speed_dial/features/history/application/history_providers.dart';
import 'package:speed_dial/features/settings/application/preferences_providers.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/contact_label.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_actions_sheet.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_card.dart';
import 'package:speed_dial/features/sync/application/connectivity_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(preferencesProvider);
    final contacts = ref.watch(visibleContactsProvider);
    final filter = ref.watch(searchFilterProvider);
    final user = ref.watch(authStateProvider).value;
    final offline = ref.watch(isOfflineProvider).value ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(_greeting(user?.firstName)),
        actions: [
          IconButton(
            tooltip: 'Reorder',
            icon: const Icon(Icons.swap_vert),
            onPressed: () => context.push('/speed-dial/reorder'),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'Profile',
              icon: CircleAvatar(
                radius: 14,
                foregroundImage: user?.photoUrl != null
                    ? NetworkImage(user!.photoUrl!)
                    : null,
                child: user?.photoUrl == null
                    ? const Icon(Icons.person, size: 16)
                    : null,
              ),
              onPressed: () => context.push('/profile'),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/contacts/pick'),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(speedDialContactsProvider);
          ref.invalidate(contactOrderProvider);
          await ref.read(speedDialContactsProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (offline)
              const SliverToBoxAdapter(child: _OfflineBanner()),
            SliverToBoxAdapter(child: _buildSearchBar(context)),
            SliverToBoxAdapter(child: _buildFilterChips(filter)),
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
              data: (list) => _buildContacts(list, prefs, filter),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    final recent = ref.watch(recentSearchesProvider);
    final query = ref.watch(searchFilterProvider).query;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SearchBar(
            controller: _searchController,
            hintText: 'Search name, nickname or number',
            leading: const Icon(Icons.search),
            elevation: const WidgetStatePropertyAll(0),
            trailing: [
              if (_searchController.text.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _searchController.clear();
                    ref.read(searchFilterProvider.notifier).setQuery('');
                  },
                ),
            ],
            onChanged: (value) =>
                ref.read(searchFilterProvider.notifier).setQuery(value),
            onSubmitted: (value) =>
                ref.read(recentSearchesProvider.notifier).add(value),
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
          ),
          // Recent searches, shown while the field is empty.
          if (query.isEmpty && recent.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final past in recent.take(5))
                    ActionChip(
                      avatar: const Icon(Icons.history, size: 16),
                      label: Text(past),
                      onPressed: () {
                        _searchController.text = past;
                        ref.read(searchFilterProvider.notifier).setQuery(past);
                      },
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.clear_all, size: 16),
                    label: const Text('Clear'),
                    onPressed: () =>
                        ref.read(recentSearchesProvider.notifier).clear(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(SearchFilterState filter) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          FilterChip(
            label: const Text('Favorites'),
            avatar: const Icon(Icons.star_rounded, size: 18),
            selected: filter.favoritesOnly,
            onSelected: (_) =>
                ref.read(searchFilterProvider.notifier).toggleFavoritesOnly(),
          ),
          const SizedBox(width: 8),
          for (final label in ContactLabel.values) ...[
            FilterChip(
              label: Text(label.displayName),
              avatar: Icon(label.icon, size: 18),
              selected: filter.labels.contains(label),
              onSelected: (_) =>
                  ref.read(searchFilterProvider.notifier).toggleLabel(label),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildContacts(
    List<SpeedDialContact> list,
    UserPreferences prefs,
    SearchFilterState filter,
  ) {
    if (list.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: filter.isActive
            ? EmptyState(
                icon: Icons.search_off,
                title: 'No matches',
                message: 'No contacts match your search or filters.',
                actionLabel: null,
              )
            : EmptyState(
                icon: Icons.dialpad_rounded,
                title: 'Your Speed Dial is empty',
                message:
                    'Add the people you call most and reach them in one tap.',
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
          (context, index) => AnimatedSwitcher(
            duration: prefs.animations
                ? const Duration(milliseconds: 250)
                : Duration.zero,
            child: ContactCard(
              key: ValueKey(list[index].id),
              contact: list[index],
              prefs: prefs,
              onTap: () => onTap(list[index]),
              onLongPress: () => onLongPress(list[index]),
            ),
          ),
          childCount: list.length,
        ),
      ),
    );
  }

  double _aspectRatio(UserPreferences prefs) {
    var ratio = switch (prefs.cardSize) {
      CardSize.compact => 1.15,
      CardSize.regular => 1.0,
      CardSize.large => 0.85,
    };
    if (prefs.showNames) ratio -= 0.08;
    if (prefs.showNumbers) ratio -= 0.08;
    return ratio;
  }

  String _greeting(String? name) {
    final hour = DateTime.now().hour;
    final period = switch (hour) {
      >= 5 && < 12 => 'Good morning',
      >= 12 && < 17 => 'Good afternoon',
      >= 17 && < 22 => 'Good evening',
      _ => 'Hello',
    };
    return name == null || name.isEmpty ? period : '$period, $name';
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
