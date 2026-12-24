import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';

import 'package:speed_dial/app/theme/app_theme.dart';
import 'package:speed_dial/features/settings/application/preferences_providers.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_card.dart';

/// Inline settings with an inert preview of the live contact grid.
class AppearanceSection extends ConsumerWidget {
  const AppearanceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesProvider);
    final contacts =
        ref.watch(orderedContactsProvider).value ?? const <SpeedDialContact>[];
    final notifier = ref.read(preferencesProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Text(
            'Appearance',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        _section(context, 'Cards per row'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              for (
                var n = UserPreferences.minColumns;
                n <= UserPreferences.maxColumns;
                n++
              )
                ButtonSegment(value: n, label: Text('$n')),
            ],
            selected: {prefs.columns},
            onSelectionChanged: (values) =>
                notifier.update((p) => p.copyWith(columns: values.single)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: _GridPreview(prefs: prefs, contacts: contacts),
            ),
          ),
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
            onSelectionChanged: (selection) =>
                notifier.update((p) => p.copyWith(themeMode: selection.first)),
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
        _enumTile<CardShape>(
          context,
          'Card shape',
          prefs.cardShape,
          CardShape.values,
          (v) => notifier.update((p) => p.copyWith(cardShape: v)),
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
        SwitchListTile(
          title: const Text('Show names'),
          value: prefs.showNames,
          onChanged: (v) => notifier.update((p) => p.copyWith(showNames: v)),
        ),
        SwitchListTile(
          title: const Text('Show phone numbers'),
          value: prefs.showNumbers,
          onChanged: (v) => notifier.update((p) => p.copyWith(showNumbers: v)),
        ),
      ],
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
          prefs.columns,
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
