import 'package:flutter_test/flutter_test.dart';

import 'package:speed_dial/core/services/phone_number_service.dart';

void main() {
  const service = PhoneNumberService();

  group('normalize', () {
    test('keeps explicit country code', () {
      expect(service.normalize('+91 98765-43210'), '+919876543210');
    });

    test('strips separators without inventing a country code', () {
      expect(service.normalize('098-765 43210'), '09876543210');
    });

    test('empty and garbage input', () {
      expect(service.normalize(''), '');
      expect(service.normalize('abc'), '');
    });
  });

  group('validation and search', () {
    test('isValid needs at least 3 digits', () {
      expect(service.isValid('12'), isFalse);
      expect(service.isValid('112'), isTrue);
      expect(service.isValid('+91 98765 43210'), isTrue);
    });

    test('matches works across formatting differences', () {
      expect(service.matches('+919876543210', '98765'), isTrue);
      expect(service.matches('+919876543210', '43210'), isTrue);
      expect(service.matches('+919876543210', '000'), isFalse);
      expect(service.matches('+919876543210', ''), isFalse);
    });
  });
}
