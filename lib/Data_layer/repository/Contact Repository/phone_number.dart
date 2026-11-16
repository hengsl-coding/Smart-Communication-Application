/// A country a phone number can come from: its calling code and how many
/// digits a national number has (after any leading trunk "0").
class PhoneCountry {
  const PhoneCountry(
    this.isoCode,
    this.name,
    this.dialCode,
    this.flag,
    this.minDigits,
    this.maxDigits, {
    this.trunkZero = true,
  });

  final String isoCode;
  final String name;

  /// Calling code without "+", e.g. "60".
  final String dialCode;
  final String flag;
  final int minDigits;
  final int maxDigits;

  /// Whether numbers are written at home with a leading "0" (dropped in the
  /// international form), as in Malaysia (012… → +60 12…).
  final bool trunkZero;
}

/// Normalises user-entered phone numbers to E.164 (e.g. `+60123456789`) so
/// duplicate contacts can be detected regardless of formatting.
///
/// Numbers without a country code are treated as Malaysian (+60):
/// `012-345 6789`, `60123456789` and `+60 12-345 6789` all normalise to
/// `+60123456789`. Numbers with "+" are checked against the country of
/// their calling code when it is one of [countries].
abstract final class PhoneNumber {
  static final RegExp _allowedChars = RegExp(r'^\+?[0-9\s\-().]+$');
  static final RegExp _nonDigits = RegExp(r'\D');

  static const PhoneCountry malaysia = PhoneCountry(
    'MY',
    'Malaysia',
    '60',
    '🇲🇾',
    8,
    10,
  );

  /// The countries offered in phone fields, Malaysia first.
  static const List<PhoneCountry> countries = [
    malaysia,
    PhoneCountry('SG', 'Singapore', '65', '🇸🇬', 8, 8, trunkZero: false),
    PhoneCountry('BN', 'Brunei', '673', '🇧🇳', 7, 7, trunkZero: false),
    PhoneCountry('ID', 'Indonesia', '62', '🇮🇩', 8, 12),
    PhoneCountry('TH', 'Thailand', '66', '🇹🇭', 8, 9),
    PhoneCountry('PH', 'Philippines', '63', '🇵🇭', 9, 10),
    PhoneCountry('VN', 'Vietnam', '84', '🇻🇳', 9, 10),
    PhoneCountry('CN', 'China', '86', '🇨🇳', 10, 11, trunkZero: false),
    PhoneCountry('HK', 'Hong Kong', '852', '🇭🇰', 8, 8, trunkZero: false),
    PhoneCountry('MO', 'Macau', '853', '🇲🇴', 8, 8, trunkZero: false),
    PhoneCountry('TW', 'Taiwan', '886', '🇹🇼', 8, 9),
    PhoneCountry('JP', 'Japan', '81', '🇯🇵', 9, 10),
    PhoneCountry('KR', 'South Korea', '82', '🇰🇷', 8, 10),
    PhoneCountry('IN', 'India', '91', '🇮🇳', 10, 10),
    PhoneCountry('BD', 'Bangladesh', '880', '🇧🇩', 10, 10),
    PhoneCountry('PK', 'Pakistan', '92', '🇵🇰', 10, 10),
    PhoneCountry('AE', 'United Arab Emirates', '971', '🇦🇪', 8, 9),
    PhoneCountry('SA', 'Saudi Arabia', '966', '🇸🇦', 8, 9),
    PhoneCountry('AU', 'Australia', '61', '🇦🇺', 9, 9),
    PhoneCountry('NZ', 'New Zealand', '64', '🇳🇿', 8, 10),
    PhoneCountry('GB', 'United Kingdom', '44', '🇬🇧', 9, 10),
    PhoneCountry(
      'US',
      'United States / Canada',
      '1',
      '🇺🇸',
      10,
      10,
      trunkZero: false,
    ),
  ];

  /// The listed country whose calling code begins [digits] (longest match).
  static PhoneCountry? countryOf(String digits) {
    PhoneCountry? best;
    for (final country in countries) {
      if (digits.startsWith(country.dialCode) &&
          (best == null || country.dialCode.length > best.dialCode.length)) {
        best = country;
      }
    }
    return best;
  }

  /// "+65 9123 4567" from [country] and what the user typed without the
  /// calling code; a leading trunk "0" is dropped. Already international
  /// input ("+…") is kept as typed.
  static String compose(PhoneCountry country, String national) {
    final typed = national.trim();
    if (typed.isEmpty || typed.startsWith('+')) return typed;
    final withoutTrunk = country.trunkZero && typed.startsWith('0')
        ? typed.substring(1).trimLeft()
        : typed;
    return '+${country.dialCode} $withoutTrunk';
  }

  /// The country and national digits of [text] (e.g. a saved E.164
  /// number), for showing it in a phone field. Without "+", Malaysia.
  static (PhoneCountry, String) split(String text) {
    final trimmed = text.trim();
    if (!trimmed.startsWith('+')) return (malaysia, trimmed);
    final digits = trimmed.replaceAll(_nonDigits, '');
    final country = countryOf(digits);
    if (country == null) return (malaysia, trimmed);
    return (country, digits.substring(country.dialCode.length));
  }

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

    final country = countryOf(digits);
    if (country != null) {
      // National number: within the country's length, never starting with
      // the trunk "0" (e.g. Malaysia 12-345 6789, 3-1234 5678).
      final national = digits.substring(country.dialCode.length);
      if (national.length < country.minDigits ||
          national.length > country.maxDigits ||
          national.startsWith('0')) {
        return null;
      }
    } else if (digits.length < 8 || digits.length > 15) {
      return null;
    }
    return '+$digits';
  }

  static bool isValid(String input) => normalise(input) != null;
}
