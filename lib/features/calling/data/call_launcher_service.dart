import 'package:url_launcher/url_launcher.dart';

import 'package:speed_dial/core/error/app_exception.dart';
import 'package:speed_dial/core/services/phone_number_service.dart';

/// Launches the platform dialer / SMS app / WhatsApp for a number.
///
/// Uses `tel:` (ACTION_DIAL) rather than direct calling, so no runtime
/// permission is required and the user always sees the number before it rings.
class CallLauncherService {
  const CallLauncherService(this._phones);

  final PhoneNumberService _phones;

  Future<void> call(String number) =>
      _launch(Uri(scheme: 'tel', path: _validated(number)), 'phone app');

  Future<void> sms(String number) =>
      _launch(Uri(scheme: 'sms', path: _validated(number)), 'messages app');

  Future<void> whatsapp(String number) {
    final digits = _phones.digitsOnly(_validated(number));
    return _launch(
      Uri.https('wa.me', '/$digits'),
      'WhatsApp',
      external: true,
    );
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
