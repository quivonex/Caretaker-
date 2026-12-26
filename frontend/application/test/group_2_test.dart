import 'package:caretaker_mobile/api/api_exception.dart';
import 'package:caretaker_mobile/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BUG-078 Validators', () {
    test('phone validator checks 10 digits starting with 6-9', () {
      expect(Validators.phone('9876543210'), isNull);
      expect(Validators.phone('6123456789'), isNull);
      expect(Validators.phone('5123456789'), isNotNull);
      expect(Validators.phone('987654321'), isNotNull);
      expect(Validators.phone('98765432100'), isNotNull);
      expect(Validators.phone('abcdefghij'), isNotNull);
    });

    test('pincode validator checks 6 digits starting with 1-9', () {
      expect(Validators.pincode('411001'), isNull);
      expect(Validators.pincode('110001'), isNull);
      expect(Validators.pincode('011001'), isNotNull);
      expect(Validators.pincode('41100'), isNotNull);
      expect(Validators.pincode('4110001'), isNotNull);
    });

    test('decimal validator rejects Infinity and NaN', () {
      expect(Validators.decimal('100.50'), isNull);
      expect(Validators.decimal('0'), isNull);
      expect(Validators.decimal('Infinity'), isNotNull);
      expect(Validators.decimal('NaN'), isNotNull);
      expect(Validators.decimal('-50'), isNotNull);
    });

    test('newPassword validator requires >= 8 chars and not all digits', () {
      expect(Validators.newPassword('Pass1234'), isNull);
      expect(Validators.newPassword('12345678'), isNotNull);
      expect(Validators.newPassword('short'), isNotNull);
    });

    test('password validator allows existing passwords on sign in', () {
      expect(Validators.password('12345678'), isNull);
      expect(Validators.password('secret'), isNull);
      expect(Validators.password(''), isNotNull);
    });
  });

  group('BUG-057 ApiException 409 handling', () {
    test('parses 409 status code or message', () {
      final exc = ApiException.fromResponse(409, {'message': 'Booking conflict.'});
      expect(exc.statusCode, 409);
      expect(exc.message, 'Booking conflict.');
    });
  });
}
