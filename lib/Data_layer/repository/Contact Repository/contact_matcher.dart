import 'trusted_contact.dart';

enum MatchOutcome { single, multiple, none }

class ContactMatch {
  const ContactMatch(this.outcome, this.candidates);

  final MatchOutcome outcome;
  final List<TrustedContact> candidates;
}

/// Resolves the `contactName` parameter of a `CALL_CONTACT` action (e.g.
/// "my daughter", "anak perempuan saya", "Mei Ling") against trusted contact
/// names and relationship labels in English or Bahasa Melayu.
///
/// One match opens the dialler, several matches require clarification and no
/// match produces a "contact not found" result (UC-04, A8-1 and A8-2).
abstract final class ContactMatcher {
  static const Set<String> _possessives = {'my', 'saya', 'aku', 'ku'};

  static const List<Set<String>> _relationshipSynonyms = [
    {'daughter', 'anak perempuan'},
    {'son', 'anak lelaki'},
    {'spouse', 'pasangan'},
    {'wife', 'isteri'},
    {'husband', 'suami'},
    {'mother', 'mom', 'mum', 'mummy', 'ibu', 'emak', 'mak'},
    {'father', 'dad', 'daddy', 'ayah', 'bapa', 'abah'},
    {'sister', 'kakak', 'adik perempuan'},
    {'brother', 'abang', 'adik lelaki'},
    {'sibling', 'adik beradik'},
    {'caregiver', 'carer', 'penjaga'},
    {'friend', 'kawan', 'sahabat'},
  ];

  static ContactMatch match(String spokenName, List<TrustedContact> contacts) {
    final query = _normalise(spokenName);
    if (query.isEmpty) return const ContactMatch(MatchOutcome.none, []);

    final relationshipAliases = {
      query,
      for (final group in _relationshipSynonyms)
        if (group.contains(query)) ...group,
    };
    final queryTokens = query.split(' ');

    final candidates = contacts.where((c) {
      if (!c.isActive) return false;
      if (relationshipAliases.contains(_normalise(c.relationshipLabel))) {
        return true;
      }
      final nameTokens = _normalise(c.name).split(' ').toSet();
      return queryTokens.every(nameTokens.contains);
    }).toList();

    final outcome = switch (candidates.length) {
      0 => MatchOutcome.none,
      1 => MatchOutcome.single,
      _ => MatchOutcome.multiple,
    };
    return ContactMatch(outcome, candidates);
  }

  static String _normalise(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty && !_possessives.contains(t))
      .join(' ');
}
