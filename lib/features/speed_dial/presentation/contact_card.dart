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

  static double spacing(UserPreferences prefs) => prefs.columns == 3 ? 8 : 12;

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
        borderRadius: BorderRadius.circular(compact ? 16 : 22),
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
              if (hasPhoto)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: const [
                        Colors.transparent,
                        Color(0x66000000),
                        Color(0xDB000000),
                      ],
                      stops: prefs.showNames && prefs.showNumbers
                          ? const [0.32, 0.66, 1]
                          : const [0.48, 0.76, 1],
                    ),
                  ),
                ),
              _ContactLabel(contact: contact, prefs: prefs, hasPhoto: hasPhoto),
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
    final base = initialsColor(ref, contact.id);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, Color.alphaBlend(const Color(0x42001122), base)],
        ),
      ),
      child: Align(
        alignment: prefs.showNames || prefs.showNumbers
            ? Alignment(0, prefs.showNames && prefs.showNumbers ? -0.45 : -0.3)
            : Alignment.center,
        child: FractionallySizedBox(
          widthFactor: 0.46,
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

class _ContactLabel extends StatelessWidget {
  const _ContactLabel({
    required this.contact,
    required this.prefs,
    required this.hasPhoto,
  });
  final SpeedDialContact contact;
  final UserPreferences prefs;
  final bool hasPhoto;

  @override
  Widget build(BuildContext context) {
    final compact = prefs.columns == 3;
    final rounded = prefs.cardShape == CardShape.circle;
    return Align(
      alignment: Alignment.bottomRight,
      child: FractionallySizedBox(
        heightFactor: prefs.showNames && prefs.showNumbers ? 0.44 : 0.34,
        child: Padding(
          padding: EdgeInsets.only(
            left: 8,
            right: rounded
                ? 18
                : compact
                ? 8
                : 12,
            bottom: rounded
                ? 13
                : compact
                ? 7
                : 10,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (prefs.showNames)
                Flexible(
                  flex: 3,
                  child: LayoutBuilder(
                    builder: (context, bounds) => Align(
                      alignment: Alignment.bottomRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: bounds.maxWidth * 1.12,
                          ),
                          child: Text(
                            contact.shownName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: switch (prefs.columns) {
                                1 => 26,
                                2 => 19,
                                _ => 16,
                              },
                              height: 1.18,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                              shadows: hasPhoto
                                  ? const [
                                      Shadow(
                                        blurRadius: 4,
                                        color: Colors.black54,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (prefs.showNumbers)
                Flexible(
                  flex: 2,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      contact.preferredPhone.number,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
