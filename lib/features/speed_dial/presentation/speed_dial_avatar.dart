import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/widgets/contact_avatar.dart';
import 'package:speed_dial/features/speed_dial/presentation/contact_colors.dart';
import 'package:speed_dial/features/contacts/application/contact_photos.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

Uint8List? contactPortrait(WidgetRef ref, SpeedDialContact contact) {
  if (contact.customPhoto != null) return contact.customPhoto;
  final photo = ref.watch(contactPhotosProvider(contact.preferredNumber));
  return contact.portrait(photo);
}

class SpeedDialAvatar extends ConsumerWidget {
  const SpeedDialAvatar({
    super.key,
    required this.contact,
    required this.radius,
  });

  final SpeedDialContact contact;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ContactAvatar(
      displayName: contact.shownName,
      radius: radius,
      initialsBackground: initialsColor(ref, contact.id),
      photo: contactPortrait(ref, contact),
    );
  }
}
