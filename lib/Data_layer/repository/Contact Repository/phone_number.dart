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
    this.groups = const [],
    this.example = '',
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

  /// How the national number is grouped when written (the last group takes
  /// any extra digits), e.g. Singapore [4, 4] → 9123 4567.
  final List<int> groups;

  /// A typical national number (digits only), shown as the hint.
  final String example;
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
    example: '123456789',
  );

  /// The countries offered in phone fields: Malaysia first, then the
  /// region and the countries Malaysians most often call.
  static const List<PhoneCountry> countries = [
    malaysia,
    PhoneCountry(
      'SG',
      'Singapore',
      '65',
      '🇸🇬',
      8,
      8,
      trunkZero: false,
      groups: [4, 4],
      example: '91234567',
    ),
    PhoneCountry(
      'BN',
      'Brunei',
      '673',
      '🇧🇳',
      7,
      7,
      trunkZero: false,
      groups: [3, 4],
      example: '7123456',
    ),
    PhoneCountry(
      'ID',
      'Indonesia',
      '62',
      '🇮🇩',
      8,
      12,
      groups: [3, 4, 4],
      example: '81234567890',
    ),
    PhoneCountry(
      'TH',
      'Thailand',
      '66',
      '🇹🇭',
      8,
      9,
      groups: [2, 3, 4],
      example: '812345678',
    ),
    PhoneCountry(
      'PH',
      'Philippines',
      '63',
      '🇵🇭',
      9,
      10,
      groups: [3, 3, 4],
      example: '9171234567',
    ),
    PhoneCountry(
      'VN',
      'Vietnam',
      '84',
      '🇻🇳',
      9,
      10,
      groups: [3, 3, 3],
      example: '912345678',
    ),
    PhoneCountry(
      'MM',
      'Myanmar',
      '95',
      '🇲🇲',
      7,
      10,
      groups: [3, 3, 4],
      example: '912345678',
    ),
    PhoneCountry(
      'KH',
      'Cambodia',
      '855',
      '🇰🇭',
      8,
      9,
      groups: [2, 3, 3],
      example: '91234567',
    ),
    PhoneCountry(
      'LA',
      'Laos',
      '856',
      '🇱🇦',
      8,
      10,
      groups: [2, 4, 4],
      example: '2012345678',
    ),
    PhoneCountry(
      'CN',
      'China',
      '86',
      '🇨🇳',
      10,
      11,
      trunkZero: false,
      groups: [3, 4, 4],
      example: '13812345678',
    ),
    PhoneCountry(
      'HK',
      'Hong Kong',
      '852',
      '🇭🇰',
      8,
      8,
      trunkZero: false,
      groups: [4, 4],
      example: '51234567',
    ),
    PhoneCountry(
      'MO',
      'Macau',
      '853',
      '🇲🇴',
      8,
      8,
      trunkZero: false,
      groups: [4, 4],
      example: '66123456',
    ),
    PhoneCountry(
      'TW',
      'Taiwan',
      '886',
      '🇹🇼',
      8,
      9,
      groups: [3, 3, 3],
      example: '912345678',
    ),
    PhoneCountry(
      'JP',
      'Japan',
      '81',
      '🇯🇵',
      9,
      10,
      groups: [2, 4, 4],
      example: '9012345678',
    ),
    PhoneCountry(
      'KR',
      'South Korea',
      '82',
      '🇰🇷',
      8,
      10,
      groups: [2, 4, 4],
      example: '1012345678',
    ),
    PhoneCountry(
      'IN',
      'India',
      '91',
      '🇮🇳',
      10,
      10,
      trunkZero: false,
      groups: [5, 5],
      example: '9876543210',
    ),
    PhoneCountry(
      'BD',
      'Bangladesh',
      '880',
      '🇧🇩',
      10,
      10,
      groups: [4, 6],
      example: '1812345678',
    ),
    PhoneCountry(
      'PK',
      'Pakistan',
      '92',
      '🇵🇰',
      10,
      10,
      groups: [3, 7],
      example: '3012345678',
    ),
    PhoneCountry(
      'LK',
      'Sri Lanka',
      '94',
      '🇱🇰',
      9,
      9,
      groups: [2, 3, 4],
      example: '712345678',
    ),
    PhoneCountry(
      'NP',
      'Nepal',
      '977',
      '🇳🇵',
      8,
      10,
      groups: [3, 7],
      example: '9841234567',
    ),
    PhoneCountry(
      'MV',
      'Maldives',
      '960',
      '🇲🇻',
      7,
      7,
      trunkZero: false,
      groups: [3, 4],
      example: '7712345',
    ),
    PhoneCountry(
      'AE',
      'United Arab Emirates',
      '971',
      '🇦🇪',
      8,
      9,
      groups: [2, 3, 4],
      example: '501234567',
    ),
    PhoneCountry(
      'SA',
      'Saudi Arabia',
      '966',
      '🇸🇦',
      8,
      9,
      groups: [2, 3, 4],
      example: '512345678',
    ),
    PhoneCountry(
      'QA',
      'Qatar',
      '974',
      '🇶🇦',
      8,
      8,
      trunkZero: false,
      groups: [4, 4],
      example: '33123456',
    ),
    PhoneCountry(
      'KW',
      'Kuwait',
      '965',
      '🇰🇼',
      8,
      8,
      trunkZero: false,
      groups: [4, 4],
      example: '50012345',
    ),
    PhoneCountry(
      'BH',
      'Bahrain',
      '973',
      '🇧🇭',
      8,
      8,
      trunkZero: false,
      groups: [4, 4],
      example: '36001234',
    ),
    PhoneCountry(
      'OM',
      'Oman',
      '968',
      '🇴🇲',
      8,
      8,
      trunkZero: false,
      groups: [4, 4],
      example: '92123456',
    ),
    PhoneCountry(
      'JO',
      'Jordan',
      '962',
      '🇯🇴',
      8,
      9,
      groups: [1, 4, 4],
      example: '790123456',
    ),
    PhoneCountry(
      'TR',
      'Turkey',
      '90',
      '🇹🇷',
      10,
      10,
      groups: [3, 3, 4],
      example: '5012345678',
    ),
    PhoneCountry(
      'EG',
      'Egypt',
      '20',
      '🇪🇬',
      9,
      10,
      groups: [2, 4, 4],
      example: '1001234567',
    ),
    PhoneCountry(
      'NG',
      'Nigeria',
      '234',
      '🇳🇬',
      8,
      10,
      groups: [3, 3, 4],
      example: '8021234567',
    ),
    PhoneCountry(
      'KE',
      'Kenya',
      '254',
      '🇰🇪',
      9,
      9,
      groups: [3, 6],
      example: '712345678',
    ),
    PhoneCountry(
      'ZA',
      'South Africa',
      '27',
      '🇿🇦',
      9,
      9,
      groups: [2, 3, 4],
      example: '711234567',
    ),
    PhoneCountry(
      'AU',
      'Australia',
      '61',
      '🇦🇺',
      9,
      9,
      groups: [3, 3, 3],
      example: '412345678',
    ),
    PhoneCountry(
      'NZ',
      'New Zealand',
      '64',
      '🇳🇿',
      8,
      10,
      groups: [2, 3, 4],
      example: '211234567',
    ),
    PhoneCountry(
      'GB',
      'United Kingdom',
      '44',
      '🇬🇧',
      9,
      10,
      groups: [4, 6],
      example: '7400123456',
    ),
    PhoneCountry(
      'IE',
      'Ireland',
      '353',
      '🇮🇪',
      7,
      9,
      groups: [2, 3, 4],
      example: '851234567',
    ),
    PhoneCountry(
      'FR',
      'France',
      '33',
      '🇫🇷',
      9,
      9,
      groups: [1, 2, 2, 2, 2],
      example: '612345678',
    ),
    PhoneCountry(
      'DE',
      'Germany',
      '49',
      '🇩🇪',
      6,
      13,
      groups: [3, 4, 4],
      example: '15123456789',
    ),
    PhoneCountry(
      'NL',
      'Netherlands',
      '31',
      '🇳🇱',
      9,
      9,
      groups: [1, 8],
      example: '612345678',
    ),
    PhoneCountry(
      'CH',
      'Switzerland',
      '41',
      '🇨🇭',
      9,
      9,
      groups: [2, 3, 2, 2],
      example: '781234567',
    ),
    PhoneCountry(
      'IT',
      'Italy',
      '39',
      '🇮🇹',
      6,
      11,
      trunkZero: false,
      groups: [3, 3, 4],
      example: '3123456789',
    ),
    PhoneCountry(
      'ES',
      'Spain',
      '34',
      '🇪🇸',
      9,
      9,
      trunkZero: false,
      groups: [3, 3, 3],
      example: '612345678',
    ),
    PhoneCountry(
      'RU',
      'Russia',
      '7',
      '🇷🇺',
      10,
      10,
      trunkZero: false,
      groups: [3, 3, 2, 2],
      example: '9123456789',
    ),
    PhoneCountry(
      'US',
      'United States / Canada',
      '1',
      '🇺🇸',
      10,
      10,
      trunkZero: false,
      groups: [3, 3, 4],
      example: '2015550123',
    ),
    PhoneCountry(
      'MX',
      'Mexico',
      '52',
      '🇲🇽',
      10,
      10,
      trunkZero: false,
      groups: [2, 4, 4],
      example: '5512345678',
    ),
    PhoneCountry(
      'BR',
      'Brazil',
      '55',
      '🇧🇷',
      10,
      11,
      groups: [2, 5, 4],
      example: '11961234567',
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
      if (country == malaysia && !_isMalaysianNumber(national)) return null;
    } else if (digits.length < 8 || digits.length > 15) {
      return null;
    }
    return '+$digits';
  }

  static bool isValid(String input) => normalise(input) != null;

  /// Malaysian numbers by their first digits (as in the national
  /// numbering plan): mobiles 011 and 015 + eight digits, other 01x +
  /// seven; Klang Valley 03 + eight; other landlines 04–09 + seven. No
  /// area code starts with 02.
  static bool _isMalaysianNumber(String national) =>
      national.isNotEmpty &&
      national.length == _malaysianLength(national);

  /// How many digits a Malaysian national number starting like [national]
  /// has; 0 when no number starts that way.
  static int _malaysianLength(String national) {
    if (national.isEmpty) return 0;
    return switch (national[0]) {
      '1' =>
        national.length < 2
            ? 9
            : (national[1] == '1' || national[1] == '5' ? 10 : 9),
      '3' => 9,
      '4' || '5' || '6' || '7' || '8' || '9' => 8,
      _ => 0,
    };
  }

  /// A Malaysian national number (no leading 0) written as people do,
  /// also while it is being typed: 12-345 6789, 11-2345 6789,
  /// 3-1234 5678, 82-123 456, 4-123 4567. Extra digits are dropped.
  static String formatMalaysian(String digits) {
    final d = digits.replaceAll(_nonDigits, '');
    if (d.isEmpty) return '';
    final length = _malaysianLength(d);
    final number = length == 0 || d.length <= length
        ? d
        : d.substring(0, length);
    final (prefix, first) = switch (number[0]) {
      '1' => (2, length == 10 ? 4 : 3),
      '3' => (1, 4),
      '8' => (2, 3),
      _ => (1, 3),
    };
    if (number.length <= prefix) return number;
    final rest = number.substring(prefix);
    final head = rest.length <= first ? rest : rest.substring(0, first);
    final tail = rest.length <= first ? '' : rest.substring(first);
    return '${number.substring(0, prefix)}-$head${tail.isEmpty ? '' : ' $tail'}';
  }

  /// [digits] of a national number in [country] written as people do
  /// there, also while typing: Malaysia 12-345 6789, Singapore 9123 4567,
  /// the US 201 555 0123. Digits past the longest number are dropped.
  static String formatNational(PhoneCountry country, String digits) {
    var d = digits.replaceAll(_nonDigits, '');
    if (country == malaysia) return formatMalaysian(d);
    if (d.length > country.maxDigits) d = d.substring(0, country.maxDigits);
    if (country.groups.isEmpty) return d;
    final parts = <String>[];
    var at = 0;
    for (var i = 0; i < country.groups.length && at < d.length; i++) {
      final last = i == country.groups.length - 1;
      final next = at + country.groups[i];
      final end = last || next > d.length ? d.length : next;
      parts.add(d.substring(at, end));
      at = end;
    }
    return parts.join(' ');
  }

  /// A saved number written for people: "+60 12-345 6789",
  /// "+65 9123 4567". Anything else is returned as it is.
  static String display(String number) {
    final e164 = normalise(number);
    if (e164 == null) return number;
    final digits = e164.substring(1);
    final country = countryOf(digits);
    if (country == null) return e164;
    final national = digits.substring(country.dialCode.length);
    return '+${country.dialCode} ${formatNational(country, national)}';
  }

  /// Whether a valid [e164] number looks typed at random rather than real:
  /// everything after the first two digits is one repeated digit
  /// (012-222 2222, 011-0000 0000). Used when adding a contact.
  static bool looksMadeUp(String e164) {
    final digits = e164.replaceAll(_nonDigits, '');
    final country = countryOf(digits);
    final national = country == null
        ? digits
        : digits.substring(country.dialCode.length);
    if (national.length < 6) return false;
    final rest = national.substring(2);
    return rest.split('').toSet().length == 1;
  }
}
