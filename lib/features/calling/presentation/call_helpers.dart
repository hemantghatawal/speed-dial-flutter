import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/core/widgets/error_view.dart';
import 'package:speed_dial/features/calling/application/call_controller.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

Future<void> performCall(
  BuildContext context,
  WidgetRef ref,
  SpeedDialContact contact, {
  String? number,
}) async {
  final controller = ref.read(callControllerProvider);
  try {
    await controller.call(contact, number: number);
  } catch (e) {
    if (context.mounted) showErrorSnackBar(context, e);
  }
}
