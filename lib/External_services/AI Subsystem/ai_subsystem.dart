/// Gateway to Heng Siang Lun's AI-Based Speech and Intent Recognition
/// Subsystem.
///
/// The real subsystem converts speech to text, recognises the intent and
/// sends a JSON action request (Table 3.1.6.1); it receives a JSON result
/// back. Until it is integrated, [SimulatedAiSubsystemExternal] stands in:
/// it turns typed English or Bahasa Melayu phrases into the same JSON
/// requests with simple keyword rules, so this subsystem can be built,
/// demonstrated and tested on its own.
abstract class AiSubsystemExternal {
  /// Recognises [utterance] and returns a JSON action request, or `null`
  /// when no supported intent was recognised.
  Future<Map<String, dynamic>?> recognise(
    String utterance, {
    required String languageCode,
  });

  /// Receives the JSON result of a request (FR6.5).
  Future<void> reportResult(Map<String, dynamic> result);
}

/// Keyword-based stand-in for the AI subsystem. It is deliberately simple:
/// it is not the AI subsystem's intent model, only a way to produce valid
/// requests for integration testing.
class SimulatedAiSubsystemExternal implements AiSubsystemExternal {
  int _nextRequestId = 1;

  /// Results reported back, most recent last (for the integration log).
  final List<Map<String, dynamic>> reportedResults = [];

  @override
  Future<Map<String, dynamic>?> recognise(
    String utterance, {
    required String languageCode,
  }) async {
    final match = _recognise(_normalise(utterance));
    if (match == null) return null;
    return {
      'requestId': 'sim-${_nextRequestId++}',
      'action': match.action,
      'parameters': match.parameters,
      'languageCode': languageCode,
    };
  }

  @override
  Future<void> reportResult(Map<String, dynamic> result) async =>
      reportedResults.add(result);

  static String _normalise(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r"[^a-z0-9:\s']"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static ({String action, Map<String, String> parameters})? _recognise(
    String text,
  ) {
    ({String action, Map<String, String> parameters}) action(
      String code, [
      Map<String, String> parameters = const {},
    ]) => (action: code, parameters: parameters);

    bool has(List<String> words) => words.any(
      (w) => RegExp('(^| )${RegExp.escape(w)}( |\$)').hasMatch(text),
    );
    String? after(List<String> prefixes) {
      for (final prefix in prefixes) {
        final match = RegExp('(^| )${RegExp.escape(prefix)}( (.*))?\$')
            .firstMatch(text);
        if (match != null) return (match.group(3) ?? '').trim();
      }
      return null;
    }

    if (text.isEmpty) return null;

    // Emergency first, so "help" is never mistaken for something else.
    if (has(['help', 'emergency', 'sos', 'tolong', 'kecemasan', 'bantuan'])) {
      return action('TRIGGER_EMERGENCY');
    }
    if (has(['stop', 'berhenti', 'diam'])) return action('STOP_SPEAKING');
    if (has(['repeat', 'again', 'ulang', 'semula'])) {
      return action('REPLAY_SPEECH');
    }
    if (has(['slower', 'slowly', 'perlahan', 'lambat'])) {
      return action('SET_SPEECH_RATE', {'speechRate': 'slow'});
    }
    if (has(['faster', 'quickly', 'laju', 'cepat'])) {
      return action('SET_SPEECH_RATE', {'speechRate': 'fast'});
    }
    if (has(['normal speed', 'kelajuan biasa'])) {
      return action('SET_SPEECH_RATE', {'speechRate': 'normal'});
    }

    final remindText = after(['remind me to', 'remind me', 'ingatkan saya']);
    if (remindText != null) return _createReminder(remindText);

    if (has(['safe zone', 'zon selamat', 'where am i', 'di mana saya'])) {
      return has(['open', 'settings', 'buka', 'tetapan'])
          ? action('OPEN_SAFE_ZONE')
          : action('CHECK_SAFE_ZONE');
    }

    final reminderName = after([
      'read my reminder',
      'read reminder',
      'baca peringatan',
    ]);
    if (reminderName != null ||
        has(['next reminder', 'peringatan seterusnya'])) {
      final name = reminderName ?? '';
      return action('READ_REMINDER', {
        'selectedReminder':
            name.isEmpty || name.contains('next') || name.contains('seterusnya')
            ? 'next'
            : name,
      });
    }
    if (has(['reminder', 'reminders', 'peringatan', 'ubat'])) {
      return action('OPEN_REMINDERS');
    }

    final readName = after([
      'read contact name',
      'read contact',
      'baca nama kenalan',
      'baca kenalan',
    ]);
    if (readName != null) {
      return action('READ_CONTACT_NAME', {
        if (readName.isNotEmpty) 'contactName': readName,
      });
    }
    final callee = after(['call', 'phone', 'telefon', 'hubungi', 'panggil']);
    if (callee != null) {
      return action('CALL_CONTACT', {
        if (callee.isNotEmpty) 'contactName': callee,
      });
    }
    if (has(['contacts', 'contact', 'kenalan'])) return action('OPEN_CONTACTS');

    if (has(['read message', 'baca mesej'])) return action('READ_MESSAGE');
    if (has(['read notification', 'baca pemberitahuan'])) {
      return action('READ_NOTIFICATION');
    }
    return null;
  }

  /// "take my medicine at 8 pm" → title + time (24-hour HH:mm).
  static ({String action, Map<String, String> parameters}) _createReminder(
    String text,
  ) {
    final time = RegExp(
      r'(?:at|pukul|jam) (\d{1,2})(?::(\d{2}))? ?(am|pm|pagi|petang|malam)?',
    ).firstMatch(text);
    var title = text;
    final parameters = <String, String>{};
    if (time != null) {
      title = text.replaceFirst(time.group(0)!, '').trim();
      var hour = int.parse(time.group(1)!);
      final minute = int.tryParse(time.group(2) ?? '') ?? 0;
      final period = time.group(3);
      if ((period == 'pm' || period == 'petang' || period == 'malam') &&
          hour < 12) {
        hour += 12;
      }
      if ((period == 'am' || period == 'pagi') && hour == 12) hour = 0;
      if (hour < 24 && minute < 60) {
        parameters['time'] =
            '${hour.toString().padLeft(2, '0')}:'
            '${minute.toString().padLeft(2, '0')}';
      }
    }
    title = title.replaceFirst(RegExp(r'^(to|untuk) '), '').trim();
    if (title.isNotEmpty) {
      parameters['title'] = title[0].toUpperCase() + title.substring(1);
    }
    if (RegExp(r'medicine|pill|tablet|ubat').hasMatch(text)) {
      parameters['category'] = 'medication';
    } else if (RegExp(r'appointment|doctor|clinic|temujanji|doktor|klinik')
        .hasMatch(text)) {
      parameters['category'] = 'appointment';
    }
    return (action: 'CREATE_REMINDER', parameters: parameters);
  }
}
