import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/form_validators.dart';

void main() {
  group('a new password', () {
    test('needs 8+ characters with a letter, a number and a symbol', () {
      expect(FormValidators.password('Secret#12'), isNull);
      expect(FormValidators.password('walk@1234'), isNull);
    });

    test('too short, or missing a letter, number or symbol, is weak', () {
      for (final weak in [
        '123456',
        'ab@1',
        'abcdefgh',
        'abcd1234',
        'abcd@efg',
        '1234@567',
      ]) {
        expect(
          FormValidators.password(weak),
          FieldError.weakPassword,
          reason: weak,
        );
      }
    });

    test('empty is required', () {
      expect(FormValidators.password(''), FieldError.required);
      expect(FormValidators.password(null), FieldError.required);
    });
  });
}
