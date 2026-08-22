import 'package:flutter/material.dart';

import 'package:speed_dial/core/widgets/contact_avatar.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

/// One speed dial tile. Rendering is driven entirely by [UserPreferences]
/// so the appearance settings preview and the home grid stay identical.
class ContactCard extends StatelessWidget {
  const ContactCard({
    super.key,
    required this.contact,
    required this.prefs,
    required this.onTap,
    required this.onLongPress,
  });

  final SpeedDialContact contact;
  final UserPreferences prefs;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final shape = _shape();
    return Semantics(
      button: true,
      label:
          'Call ${contact.shownName}${contact.isFavorite ? ', favorite' : ''}',
      child: Material(
        color: _background(scheme),
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ContactAvatar(
                      displayName: contact.shownName,
                      radius: _avatarRadius(),
                    ),
                    if (contact.isFavorite)
                      Positioned(
                        right: -4,
                        top: -4,
                        child: Icon(Icons.star_rounded,
                            size: 18, color: scheme.tertiary),
                      ),
                  ],
                ),
                if (prefs.showNames) ...[
                  const SizedBox(height: 8),
                  Text(
                    contact.shownName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ],
                if (prefs.showNumbers) ...[
                  const SizedBox(height: 2),
                  Text(
                    contact.preferredPhone.number,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _avatarRadius() {
    final base = switch (prefs.avatarSize) {
      AvatarSize.small => 22.0,
      AvatarSize.medium => 28.0,
      AvatarSize.large => 34.0,
    };
    final sizeFactor = switch (prefs.cardSize) {
      CardSize.compact => 0.85,
      CardSize.regular => 1.0,
      CardSize.large => 1.15,
    };
    return base * sizeFactor;
  }

  ShapeBorder _shape() => switch (prefs.cardShape) {
        CardShape.rounded =>
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        CardShape.circle =>
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(48)),
        CardShape.squircle => ContinuousRectangleBorder(
            borderRadius: BorderRadius.circular(48)),
      };

  Color _background(ColorScheme scheme) {
    switch (prefs.cardBackground) {
      case CardBackground.solid:
        return scheme.surfaceContainerHigh;
      case CardBackground.tinted:
        return scheme.secondaryContainer.withValues(alpha: 0.45);
      case CardBackground.labelColor:
        final label = contact.labels.firstOrNull;
        return label == null
            ? scheme.surfaceContainerHigh
            : label.color.withValues(alpha: 0.18);
    }
  }
}

/// List-layout row for the same contact.
class ContactListTile extends StatelessWidget {
  const ContactListTile({
    super.key,
    required this.contact,
    required this.prefs,
    required this.onTap,
    required this.onLongPress,
  });

  final SpeedDialContact contact;
  final UserPreferences prefs;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      onTap: onTap,
      onLongPress: onLongPress,
      leading: ContactAvatar(displayName: contact.shownName, radius: 24),
      title: Text(
        contact.shownName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: prefs.showNumbers
          ? Text(contact.preferredPhone.number,
              maxLines: 1, overflow: TextOverflow.ellipsis)
          : null,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (contact.isFavorite)
            Icon(Icons.star_rounded, color: scheme.tertiary, size: 20),
          const SizedBox(width: 4),
          Icon(Icons.call, color: scheme.primary),
        ],
      ),
    );
  }
}
