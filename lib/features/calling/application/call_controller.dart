import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:speed_dial/features/calling/data/call_launcher_service.dart';
import 'package:speed_dial/features/speed_dial/application/speed_dial_providers.dart';
import 'package:speed_dial/features/speed_dial/domain/speed_dial_contact.dart';

final callLauncherProvider = Provider<CallLauncherService>(
  (ref) => CallLauncherService(ref.watch(phoneNumberServiceProvider)),
);

class CallController {
  CallController(this._ref);

  final Ref _ref;

  bool _calling = false;

  Future<void> call(SpeedDialContact contact, {String? number}) async {
    if (_calling) return;
    _calling = true;
    try {
      await _ref
          .read(callLauncherProvider)
          .call(number ?? contact.preferredNumber);
    } finally {
      _calling = false;
    }
  }

  Future<void> sms(SpeedDialContact contact) async {
    await _ref.read(callLauncherProvider).sms(contact.preferredNumber);
  }

  Future<void> whatsapp(SpeedDialContact contact) async {
    await _ref.read(callLauncherProvider).whatsapp(contact.preferredNumber);
  }
}

final callControllerProvider = Provider<CallController>(CallController.new);
