import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/calling/application/call_controller.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

/// Runs the full call flow: optional confirmation dialog → dial → log.
/// Shared by the card tap, long-press menu, details screen and history.
Future<void> performCall(
  BuildContext context,
  WidgetRef ref,
  SpeedDialContact contact, {
  String? number,
}) async {
  final controller = ref.read(callControllerProvider);
  if (controller.needsConfirmation) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Call ${contact.shownName}?'),
        content: Text(number ?? contact.preferredPhone.number),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.call),
            label: const Text('Call'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
  }
  try {
    await controller.call(contact, number: number);
  } catch (e) {
    if (context.mounted) showErrorSnackBar(context, e);
  }
}

Future<void> performSms(
  BuildContext context,
  WidgetRef ref,
  SpeedDialContact contact,
) async {
  try {
    await ref.read(callControllerProvider).sms(contact);
  } catch (e) {
    if (context.mounted) showErrorSnackBar(context, e);
  }
}

Future<void> performWhatsApp(
  BuildContext context,
  WidgetRef ref,
  SpeedDialContact contact,
) async {
  try {
    await ref.read(callControllerProvider).whatsapp(contact);
  } catch (e) {
    if (context.mounted) showErrorSnackBar(context, e);
  }
}
