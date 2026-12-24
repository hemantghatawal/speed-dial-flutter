import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speed_dial/core/services/phone_number_service.dart';
import 'package:speed_dial/features/calling/data/call_launcher_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  const calls = MethodChannel('speed_dial/calls');
  const launcher = CallLauncherService(PhoneNumberService());
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(permissions, null);
    messenger.setMockMethodCallHandler(calls, null);
  });

  test(
    'a granted Android call dispatches the normalized number without another prompt',
    () async {
      final events = <String>[];
      messenger.setMockMethodCallHandler(permissions, (call) async {
        events.add(call.method);
        return 1;
      });
      messenger.setMockMethodCallHandler(calls, (call) async {
        events.add(call.method);
        expect(call.arguments, '+12025550101');
        return true;
      });
      await launcher.call('+1 (202) 555-0101');
      expect(events, ['checkPermissionStatus', 'call']);
    },
  );
}
