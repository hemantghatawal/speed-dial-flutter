import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/core/services/phone_number_service.dart';

/// Launches the platform dialer / SMS app / WhatsApp for a number.
class CallLauncherService {
  const CallLauncherService(this._phones);

  final PhoneNumberService _phones;

  static const _channel = MethodChannel('speed_dial/calls');

  Future<void> call(String number) async {
    final target = _validated(number);
    if (defaultTargetPlatform == TargetPlatform.android &&
        RegExp(r'^\+?[0-9]{3,15}$').hasMatch(target)) {
      try {
        final granted =
            await Permission.phone.isGranted ||
            (await Permission.phone.request()).isGranted;
        if (granted &&
            await _channel.invokeMethod<bool>('call', target) == true) {
          return;
        }
      } on PlatformException {
        // A device policy may restrict direct calls. Keep the dialer usable.
      }
    }
    await _launch(Uri(scheme: 'tel', path: target), 'phone app');
  }

  Future<void> sms(String number) =>
      _launch(Uri(scheme: 'sms', path: _validated(number)), 'messages app');

  Future<void> whatsapp(String number) {
    final digits = _phones.digitsOnly(_validated(number));
    return _launch(Uri.https('wa.me', '/$digits'), 'WhatsApp', external: true);
  }

  String _validated(String number) {
    if (!_phones.isValid(number)) {
      throw PlatformActionException('"$number" is not a valid phone number');
    }
    return _phones.normalize(number);
  }

  Future<void> _launch(Uri uri, String appName, {bool external = false}) async {
    final ok = await launchUrl(
      uri,
      mode: external
          ? LaunchMode.externalApplication
          : LaunchMode.platformDefault,
    );
    if (!ok) {
      throw PlatformActionException('Could not open $appName');
    }
  }
}
