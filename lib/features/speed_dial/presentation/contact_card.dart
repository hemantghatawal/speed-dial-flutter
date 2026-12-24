import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/widgets/contact_avatar.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_colors.dart';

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
    this.onLongPress,
  });

  final SpeedDialContact contact;
  final UserPreferences prefs;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  static double aspectRatio(UserPreferences prefs) {
    return prefs.showNumbers && prefs.showNames ? 0.85 : 1.0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = contactPortrait(ref, contact);
    final hasPhoto = bytes != null && bytes.isNotEmpty;
    final compact = prefs.columns == 3;
    final rounded = prefs.cardShape == CardShape.circle;
    final shape = switch (prefs.cardShape) {
      CardShape.square => const RoundedRectangleBorder(),
      CardShape.rounded => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(compact ? 13 : 18),
      ),
      CardShape.circle => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(40),
      ),
    };
    final fallback = _Initials(contact: contact, prefs: prefs);

    return Semantics(
      button: true,
      label:
          'Call ${contact.shownName}${contact.isFavorite ? ', favorite' : ''}',
      onTap: onTap,
      onLongPress: onLongPress,
      onLongPressHint: onLongPress == null ? null : 'Contact options',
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
                              fontSize: switch (prefs.columns) {
                                1 => 26,
                                2 => 20,
                                _ => 16,
                              },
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

class _Initials extends ConsumerWidget {
  const _Initials({required this.contact, required this.prefs});
  final SpeedDialContact contact;
  final UserPreferences prefs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ColoredBox(
      color: initialsColor(ref, contact.id),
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
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
