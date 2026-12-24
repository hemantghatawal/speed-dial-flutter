import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';

import 'package:speed_dial/app/theme/app_theme.dart';
import 'package:speed_dial/features/settings/application/preferences_providers.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_card.dart';

/// Theme, accent, text size, and full grid/card customization with a live
/// preview rendered by the same ContactCard widget the home grid uses.
class AppearanceSettingsScreen extends ConsumerWidget {
  const AppearanceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesProvider);
    final contacts =
        ref.watch(orderedContactsProvider).value ?? const <SpeedDialContact>[];
    final notifier = ref.read(preferencesProvider.notifier);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          if (contacts.length > 1)
            ListTile(
              leading: const Icon(Icons.swap_vert_rounded),
              title: const Text('Reorder contacts'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/speed-dial/reorder'),
            ),
          _section(context, 'Theme'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('Light'),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_outlined),
                  label: Text('Auto'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('Dark'),
                ),
              ],
              selected: {prefs.themeMode},
              onSelectionChanged: (selection) => notifier.update(
                (p) => p.copyWith(themeMode: selection.first),
              ),
            ),
          ),
          _section(context, 'Accent color'),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final color in kAccentChoices)
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: _AccentDot(
                      color: color,
                      selected: prefs.accentColor == color?.toARGB32(),
                      onTap: () => notifier.update(
                        (p) => p.copyWith(accentColor: () => color?.toARGB32()),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _section(context, 'Text size'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Slider(
              value: prefs.fontScale,
              min: 0.85,
              max: 1.4,
              divisions: 11,
              label: '${(prefs.fontScale * 100).round()}%',
              onChanged: (value) =>
                  notifier.update((p) => p.copyWith(fontScale: value)),
            ),
          ),
          _section(context, 'Layout'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<GridLayout>(
              segments: const [
                ButtonSegment(
                  value: GridLayout.grid,
                  icon: Icon(Icons.grid_view_rounded),
                  label: Text('Grid'),
                ),
                ButtonSegment(
                  value: GridLayout.list,
                  icon: Icon(Icons.view_list_rounded),
                  label: Text('List'),
                ),
              ],
              selected: {prefs.layout},
              onSelectionChanged: (selection) =>
                  notifier.update((p) => p.copyWith(layout: selection.first)),
            ),
          ),
          if (prefs.layout == GridLayout.grid) ...[
            ListTile(
              title: const Text('Cards per row'),
              subtitle: Slider(
                value: prefs.columns.toDouble(),
                min: UserPreferences.minColumns.toDouble(),
                max: UserPreferences.maxColumns.toDouble(),
                divisions:
                    UserPreferences.maxColumns - UserPreferences.minColumns,
                label: '${prefs.columns}',
                onChanged: (value) =>
                    notifier.update((p) => p.copyWith(columns: value.round())),
              ),
              trailing: Text(
                '${prefs.columns}',
                style: theme.textTheme.headlineSmall,
              ),
            ),
            _enumTile<CardShape>(
              context,
              'Card shape',
              prefs.cardShape,
              CardShape.values,
              (v) => notifier.update((p) => p.copyWith(cardShape: v)),
            ),
            _enumTile<CardSize>(
              context,
              'Card size',
              prefs.cardSize,
              CardSize.values,
              (v) => notifier.update((p) => p.copyWith(cardSize: v)),
            ),
            _enumTile<AvatarSize>(
              context,
              'Initials size',
              prefs.avatarSize,
              AvatarSize.values,
              (v) => notifier.update((p) => p.copyWith(avatarSize: v)),
            ),
            _enumTile<CardBackground>(
              context,
              'Background without a photo',
              prefs.cardBackground,
              CardBackground.values,
              (v) => notifier.update((p) => p.copyWith(cardBackground: v)),
            ),
          ],
          SwitchListTile(
            title: const Text('Show names'),
            value: prefs.showNames,
            onChanged: (v) => notifier.update((p) => p.copyWith(showNames: v)),
          ),
          SwitchListTile(
            title: const Text('Show phone numbers'),
            value: prefs.showNumbers,
            onChanged: (v) =>
                notifier.update((p) => p.copyWith(showNumbers: v)),
          ),
          _section(context, 'Preview'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _GridPreview(prefs: prefs, contacts: contacts),
          ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
    child: Text(title, style: Theme.of(context).textTheme.titleSmall),
  );

  Widget _enumTile<T extends Enum>(
    BuildContext context,
    String title,
    T current,
    List<T> values,
    ValueChanged<T> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            children: [
              for (final value in values)
                ChoiceChip(
                  label: Text(_pretty(value.name)),
                  selected: current == value,
                  showCheckmark: false,
                  onSelected: (_) => onChanged(value),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _pretty(String name) =>
      name[0].toUpperCase() + name.substring(1).replaceAll('Color', ' color');
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color? color; // null = dynamic (Material You)
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color ?? scheme.surfaceContainerHigh,
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 3 : 1,
          ),
        ),
        child: color == null
            ? Icon(Icons.auto_awesome, size: 20, color: scheme.primary)
            : selected
            ? const Icon(Icons.check, color: Colors.white, size: 20)
            : null,
      ),
    );
  }
}

/// Show the same contacts and proportions as the grid without enabling calls.
class _GridPreview extends StatelessWidget {
  const _GridPreview({required this.prefs, required this.contacts});
  final List<SpeedDialContact> contacts;

  final UserPreferences prefs;

  static final _samples = [
    for (final (i, name) in ['Mom', 'Alex Chen', 'Priya S', 'Work'].indexed)
      SpeedDialContact(
        id: 'preview-$i',
        displayName: name,
        phoneNumbers: const [
          ContactPhone(
            label: 'mobile',
            number: '98765 43210',
            normalized: '9876543210',
          ),
        ],
        preferredNumber: '9876543210',
        isFavorite: i == 0,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: prefs.columns,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: ContactCard.aspectRatio(prefs),
      children: [
        for (final contact in (contacts.isEmpty ? _samples : contacts).take(
          prefs.columns * 2,
        ))
          ContactCard(
            contact: contact,
            prefs: prefs,
            onTap: () {},
            onLongPress: () {},
          ),
      ],
    );
  }
}
