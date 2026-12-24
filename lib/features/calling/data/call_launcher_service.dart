import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/core/services/phone_number_service.dart';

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
    if (!await launchUrl(Uri(scheme: 'tel', path: target))) {
      throw PlatformActionException('Could not open phone app');
    }
  }

  String _validated(String number) {
    if (!_phones.isValid(number)) {
      throw PlatformActionException('"$number" is not a valid phone number');
    }
    return _phones.normalize(number);
  }
}
