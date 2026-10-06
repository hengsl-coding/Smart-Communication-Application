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
}
