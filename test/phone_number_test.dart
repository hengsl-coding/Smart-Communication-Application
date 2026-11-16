import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/phone_number.dart';

void main() {
  group('PhoneNumber.normalise', () {
    test('treats local Malaysian formats as +60', () {
      expect(PhoneNumber.normalise('012-345 6789'), '+60123456789');
      expect(PhoneNumber.normalise('011-2345 6789'), '+601123456789');
      expect(PhoneNumber.normalise('03-1234 5678'), '+60312345678');
      expect(PhoneNumber.normalise('60123456789'), '+60123456789');
    });

    test('keeps explicit international numbers', () {
      expect(PhoneNumber.normalise('+60 12-345 6789'), '+60123456789');
      expect(PhoneNumber.normalise('+65 9123 4567'), '+6591234567');
      expect(PhoneNumber.normalise('0065 9123 4567'), '+6591234567');
    });

    test('rejects invalid input', () {
      expect(PhoneNumber.normalise(''), isNull);
      expect(PhoneNumber.normalise('abc'), isNull);
      expect(PhoneNumber.normalise('012-34'), isNull);
      expect(PhoneNumber.normalise('999'), isNull);
      expect(PhoneNumber.normalise('1+60123456789'), isNull);
    });
  });

  group('Countries', () {
    PhoneCountry country(String iso) =>
        PhoneNumber.countries.firstWhere((c) => c.isoCode == iso);

    test('typed at home, joined with the chosen country', () {
      // Malaysia drops the trunk 0; Singapore has none.
      expect(
        PhoneNumber.normalise(
          PhoneNumber.compose(PhoneNumber.malaysia, '012-345 6789'),
        ),
        '+60123456789',
      );
      expect(
        PhoneNumber.normalise(PhoneNumber.compose(country('SG'), '9123 4567')),
        '+6591234567',
      );
      expect(
        PhoneNumber.normalise(
          PhoneNumber.compose(country('GB'), '07911 123456'),
        ),
        '+447911123456',
      );
      expect(
        PhoneNumber.normalise(
          PhoneNumber.compose(country('US'), '(415) 555-2671'),
        ),
        '+14155552671',
      );
      // An international number typed in full is kept.
      expect(
        PhoneNumber.compose(country('SG'), '+60 12-345 6789'),
        '+60 12-345 6789',
      );
    });

    test('each country checks its own length', () {
      expect(PhoneNumber.isValid('+65 9123 456'), isFalse, reason: 'SG 7');
      expect(PhoneNumber.isValid('+1 415 555 267'), isFalse, reason: 'US 9');
      expect(PhoneNumber.isValid('+86 138 0013 8000'), isTrue);
      // A country not in the list: any 8–15 digits.
      expect(PhoneNumber.isValid('+49 30 123456'), isTrue);
    });

    test('a saved number is split back into country and number', () {
      final (sg, national) = PhoneNumber.split('+6591234567');
      expect(sg.isoCode, 'SG');
      expect(national, '91234567');
      // Longest calling code wins: +852 is Hong Kong, not +85…
      expect(PhoneNumber.split('+85291234567').$1.isoCode, 'HK');
      // No "+": Malaysia, as typed.
      expect(PhoneNumber.split('012-345 6789').$1, PhoneNumber.malaysia);
    });
  });
}
