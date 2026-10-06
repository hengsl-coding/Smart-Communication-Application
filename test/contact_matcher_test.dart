import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Contact Repository/contact_matcher.dart';

import 'test_helpers.dart';

void main() {
  final contacts = [
    buildContact(id: 'mei', name: 'Mei Ling', relationship: 'Daughter'),
    buildContact(id: 'ali', name: 'Ali bin Ahmad', relationship: 'Son'),
    buildContact(id: 'siti', name: 'Siti', relationship: 'Anak perempuan'),
    buildContact(id: 'nurse', name: 'Nurse Tan', relationship: 'Caregiver'),
  ];

  test('"Call my daughter" matches every daughter in either language', () {
    final result = ContactMatcher.match('my daughter', contacts);
    expect(result.outcome, MatchOutcome.multiple);
    expect(
      result.candidates.map((c) => c.contactId),
      unorderedEquals(['mei', 'siti']),
    );
  });

  test('Malay relationship with possessive matches a single son', () {
    final result = ContactMatcher.match('anak lelaki saya', contacts);
    expect(result.outcome, MatchOutcome.single);
    expect(result.candidates.single.contactId, 'ali');
  });

  test('matches by name tokens, case-insensitively', () {
    expect(
      ContactMatcher.match('ALI', contacts).candidates.single.contactId,
      'ali',
    );
    expect(
      ContactMatcher.match('mei ling', contacts).outcome,
      MatchOutcome.single,
    );
    expect(
      ContactMatcher.match('penjaga', contacts).candidates.single.contactId,
      'nurse',
    );
  });

  test('returns none for unknown or empty names', () {
    expect(
      ContactMatcher.match('grandson', contacts).outcome,
      MatchOutcome.none,
    );
    expect(ContactMatcher.match('  my ', contacts).outcome, MatchOutcome.none);
  });
}
