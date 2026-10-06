/// Normalises user-entered phone numbers to E.164 (e.g. `+60123456789`) so
/// duplicate contacts can be detected regardless of formatting.
///
/// Numbers without a country code are treated as Malaysian (+60):
/// `012-345 6789`, `60123456789` and `+60 12-345 6789` all normalise to
/// `+60123456789`.
abstract final class PhoneNumber {
  static final RegExp _allowedChars = RegExp(r'^\+?[0-9\s\-().]+$');
  static final RegExp _nonDigits = RegExp(r'\D');

  /// Returns the E.164 form, or `null` when [input] is not a valid number.
  static String? normalise(String input) {
    final trimmed = input.trim();
    if (!_allowedChars.hasMatch(trimmed)) return null;

    var digits = trimmed.replaceAll(_nonDigits, '');
    if (!trimmed.startsWith('+')) {
      if (digits.startsWith('00')) {
        digits = digits.substring(2);
      } else if (digits.startsWith('0')) {
        digits = '60${digits.substring(1)}';
      } else if (!digits.startsWith('60')) {
        return null;
      }
    }

    if (digits.startsWith('60')) {
      // Malaysian subscriber numbers: 8-10 digits after the country code,
      // never starting with 0 (e.g. 12-345 6789, 3-1234 5678).
      final subscriber = digits.substring(2);
      if (subscriber.length < 8 ||
          subscriber.length > 10 ||
          subscriber.startsWith('0')) {
        return null;
      }
    } else if (digits.length < 8 || digits.length > 15) {
      return null;
    }
    return '+$digits';
  }

  static bool isValid(String input) => normalise(input) != null;
}
