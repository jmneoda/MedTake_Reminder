import 'package:flutter_test/flutter_test.dart';
import 'package:medtake_reminder/core/utils/validators.dart';

void main() {
  group('Validators.fullName', () {
    test('accepts letters and spaces', () {
      expect(Validators.fullName('Maria Santos'), isNull);
      expect(Validators.fullName('José Ñunez'), isNull);
    });

    test('rejects digits and punctuation', () {
      expect(Validators.fullName('Maria2'), isNotNull);
      expect(Validators.fullName('Anne-Marie'), isNotNull);
    });
  });

  group('Validators.philippinesMobileNumber', () {
    test('accepts a ten-digit mobile number starting with 9', () {
      expect(Validators.philippinesMobileNumber('9123456789'), isNull);
    });

    test('rejects non-digits, country prefixes, and invalid lengths', () {
      expect(Validators.philippinesMobileNumber('+639123456789'), isNotNull);
      expect(Validators.philippinesMobileNumber('8123456789'), isNotNull);
      expect(Validators.philippinesMobileNumber('912345678'), isNotNull);
    });
  });

  test('password validator requires at least eight characters', () {
    expect(Validators.password('1234567'), isNotNull);
    expect(Validators.password('12345678'), isNull);
  });
}
