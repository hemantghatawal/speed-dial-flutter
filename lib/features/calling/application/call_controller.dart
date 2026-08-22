import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/features/calling/data/call_launcher_service.dart';
import 'package:speed_dial/features/settings/application/preferences_providers.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_actions.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

final callLauncherProvider = Provider<CallLauncherService>(
  (ref) => CallLauncherService(ref.watch(phoneNumberServiceProvider)),
);

/// Orchestrates a call/SMS/WhatsApp action: haptics → launch → usage logging.
/// Confirmation (when enabled) is the UI's job — it owns the dialog.
class CallController {
  CallController(this._ref);

  final Ref _ref;

  bool get needsConfirmation =>
      _ref.read(preferencesProvider).confirmBeforeCall;

  Future<void> call(SpeedDialContact contact, {String? number}) async {
    _haptic();
    await _ref
        .read(callLauncherProvider)
        .call(number ?? contact.preferredNumber);
    _ref.read(speedDialActionsProvider).logCall(contact);
  }

  Future<void> sms(SpeedDialContact contact) async {
    _haptic();
    await _ref.read(callLauncherProvider).sms(contact.preferredNumber);
  }

  Future<void> whatsapp(SpeedDialContact contact) async {
    _haptic();
    await _ref.read(callLauncherProvider).whatsapp(contact.preferredNumber);
  }

  void _haptic() {
    if (_ref.read(preferencesProvider).haptics) {
      HapticFeedback.mediumImpact();
    }
  }
}

final callControllerProvider = Provider<CallController>(CallController.new);
