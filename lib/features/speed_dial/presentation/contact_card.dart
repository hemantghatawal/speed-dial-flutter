import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/widgets/contact_avatar.dart';

import 'package:speed_dial/features/speed_dial/presentation/speed_dial_avatar.dart';
import 'package:speed_dial/features/settings/domain/user_preferences.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

/// One speed dial tile. Rendering is driven entirely by [UserPreferences]
/// so the appearance settings preview and the home grid stay identical.
class ContactCard extends ConsumerWidget {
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

  static double aspectRatio(UserPreferences prefs) {
    final ratio = switch (prefs.cardSize) {
      CardSize.compact => 1.12,
      CardSize.regular => 1.0,
      CardSize.large => 0.82,
    };
    return prefs.showNumbers && prefs.showNames ? ratio * 0.85 : ratio;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = contactPortrait(ref, contact);
    final hasPhoto = bytes != null && bytes.isNotEmpty;
    final compact = prefs.columns == 4;
    final rounded = prefs.cardShape == CardShape.circle;
    final radius = BorderRadius.circular(
      rounded
          ? 40
          : compact
          ? 13
          : 18,
    );
    final shape = prefs.cardShape == CardShape.squircle
        ? ContinuousRectangleBorder(borderRadius: BorderRadius.circular(38))
        : RoundedRectangleBorder(borderRadius: radius);
    final fallback = _Initials(contact: contact, prefs: prefs);

    return Semantics(
      button: true,
      label:
          'Call ${contact.shownName}${contact.isFavorite ? ', favorite' : ''}',
      onTap: onTap,
      onLongPress: onLongPress,
      onLongPressHint: 'Contact options',
      excludeSemantics: true,
      child: Material(
        clipBehavior: Clip.antiAlias,
        shape: shape,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (hasPhoto)
              Image.memory(
                bytes,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.2),
                errorBuilder: (_, _, _) => fallback,
              )
            else
              fallback,
            if (prefs.showNames || prefs.showNumbers) ...[
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0x22000000),
                      Color(0xcf000000),
                    ],
                    stops: [0.38, 0.58, 1],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  6,
                  4,
                  rounded
                      ? 18
                      : compact
                      ? 7
                      : 11,
                  rounded
                      ? 14
                      : compact
                      ? 6
                      : 9,
                ),
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (prefs.showNumbers)
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              contact.preferredPhone.number,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ),
                      if (prefs.showNames)
                        Flexible(
                          child: Text(
                            contact.shownName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: compact
                                  ? 14
                                  : prefs.columns == 2
                                  ? 20
                                  : 16,
                              height: 1.18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.25,
                              shadows: const [
                                Shadow(blurRadius: 5, color: Colors.black54),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (contact.isFavorite)
              Positioned(
                top: rounded ? 12 : 6,
                left: rounded ? 12 : 6,
                child: const CircleAvatar(
                  radius: 10,
                  backgroundColor: Color(0x75000000),
                  child: Icon(
                    Icons.star_rounded,
                    size: 15,
                    color: Color(0xffffda74),
                  ),
                ),
              ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                onLongPress: onLongPress,
                enableFeedback: false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.contact, required this.prefs});
  final SpeedDialContact contact;
  final UserPreferences prefs;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const colors = [
      Color(0xff24685f),
      Color(0xff59558c),
      Color(0xff904c47),
      Color(0xff335d81),
      Color(0xff876134),
    ];
    final tint = colors[contact.id.hashCode % colors.length];
    final solid = prefs.cardBackground == CardBackground.solid;
    return ColoredBox(
      color: solid ? scheme.primary : tint,
      child: Align(
        alignment: prefs.showNames || prefs.showNumbers
            ? const Alignment(0, -0.27)
            : Alignment.center,
        child: FractionallySizedBox(
          widthFactor: switch (prefs.avatarSize) {
            AvatarSize.small => 0.28,
            AvatarSize.medium => 0.38,
            AvatarSize.large => 0.46,
          },
          heightFactor: 0.4,
          child: FittedBox(
            child: Text(
              ContactAvatar.initials(contact.shownName),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: solid ? scheme.onPrimary : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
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
      leading: SpeedDialAvatar(contact: contact, radius: 24),
      title: Text(
        contact.shownName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: prefs.showNumbers
          ? Text(
              contact.preferredPhone.number,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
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
