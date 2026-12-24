import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:speed_dial/firebase_options.dart';

void main() {
  test(
    'Android and Flutter use the same Firebase app and Google sign-in client',
    () {
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      final packageName = RegExp(
        r'applicationId\s*=\s*"([^"]+)"',
      ).firstMatch(gradle)!.group(1)!;
      final config = jsonDecode(
        File('android/app/google-services.json').readAsStringSync(),
      );
      final client = (config['client'] as List).singleWhere(
        (item) =>
            item['client_info']['android_client_info']['package_name'] ==
            packageName,
      );
      const options = DefaultFirebaseOptions.android;
      expect(config['project_info']['project_id'], options.projectId);
      expect(client['client_info']['mobilesdk_app_id'], options.appId);
      expect(
        (client['oauth_client'] as List).map((c) => c['client_type']),
        containsAll([1, 3]),
      );
    },
  );
}
