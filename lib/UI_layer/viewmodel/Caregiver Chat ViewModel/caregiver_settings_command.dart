/// A setting the caregiver's AI Assistant can change when asked ("make the
/// text bigger", "tukar ke Bahasa Melayu", "turn off Soon's Safe-Zone
/// alerts").
enum CaregiverSetting {
  /// 'en' or 'ms'.
  language,

  /// 'slow', 'normal' or 'fast'.
  speechRate,

  /// 'standard', 'large' or 'extraLarge'.
  textSize,

  // On or off ('on' / 'off'):
  highContrast,
  readAloud,
  assistantActs,
  wakeWord,

  /// For one person they look after ([SettingChange.linkId]).
  emergencyAlerts,
  safeZoneAlerts,
}

/// A change to make: the setting, its new value, and the person for an
/// alert setting.
typedef SettingChange = ({
  CaregiverSetting setting,
  String value,
  String? linkId,
});

/// Reads and changes the settings (the app's own view models).
abstract interface class CaregiverSettingsAccess {
  /// The value now ('on', 'large', 'ms'...), `null` if unknown.
  String? current(CaregiverSetting setting, String? linkId);

  /// Makes [change]; `false` when it could not (for example the
  /// microphone is not allowed for "Hi Po").
  Future<bool> apply(SettingChange change);
}

/// Understands a request to change a setting, in English or Malay. A
/// question ("how do Safe Zone alerts work?") is never one, and a change
/// needs a word asking for it ("turn on", "make", "tukar"...).
class CaregiverSettingsCommands {
  const CaregiverSettingsCommands();

  static const List<String> _questions = [
    'how ',
    'what ',
    'why ',
    'when ',
    'where ',
    'which ',
    'can you explain',
    'bagaimana',
    'apakah',
    'kenapa',
    'mengapa',
  ];

  static const List<String> _offWords = [
    'turn off',
    'switch off',
    'disable',
    'stop',
    "don't",
    'do not',
    'dont',
    'mute',
    'no more',
    'off',
    'matikan',
    'tutup',
    'jangan',
    'berhenti',
  ];

  static const List<String> _onWords = [
    'turn on',
    'switch on',
    'enable',
    'activate',
    'start',
    'on',
    'hidupkan',
    'aktifkan',
    'nyalakan',
    'buka',
  ];

  static const List<String> _changeWords = [
    'make',
    'change',
    'set',
    'switch',
    'use',
    'put',
    'can you',
    'please',
    'i want',
    'tukar',
    'jadikan',
    'guna',
    'tolong',
    'ubah',
    'speak',
    'talk',
    'read',
    'cakap',
  ];

  static bool _has(String lower, String word) =>
      RegExp('[^a-z]${RegExp.escape(word)}[^a-z\']').hasMatch(lower);

  /// The change [text] asks for, or `null`. [people] are those they look
  /// after (for an alert setting); [current] gives the value now (so
  /// "bigger" goes one step up from it).
  SettingChange? parse(
    String text, {
    required List<({String linkId, String name})> people,
    required String? Function(CaregiverSetting setting, String? linkId) current,
  }) {
    final lower = ' ${text.toLowerCase().replaceAll('’', "'")} ';
    if (_questions.any((q) => lower.trimLeft().startsWith(q.trim()))) {
      return null;
    }
    bool any(List<String> words) => words.any((w) => _has(lower, w));
    final off = any(_offWords);
    final on = any(_onWords);
    final asks = off || on || any(_changeWords);
    if (!asks) return null;
    String onOff() => off ? 'off' : 'on';
    SettingChange change(CaregiverSetting s, String v, [String? linkId]) =>
        (setting: s, value: v, linkId: linkId);

    // An alert setting for one person.
    final emergency = any(const [
      'emergency alerts',
      'emergency alert',
      'sos alerts',
      'sos alert',
      'amaran kecemasan',
    ]);
    final safeZone = any(const [
      'safe zone alerts',
      'safe-zone alerts',
      'safe zone alert',
      'safe-zone alert',
      'amaran zon selamat',
    ]);
    if ((emergency || safeZone) && (on || off)) {
      final named = [
        for (final p in people)
          if (p.name.trim().isNotEmpty &&
              (_has(lower, p.name.trim().toLowerCase()) ||
                  _has(
                    lower,
                    p.name.trim().toLowerCase().split(RegExp(r'\s+')).first,
                  )))
            p,
      ];
      final person = named.length == 1
          ? named.single
          : named.isEmpty && people.length == 1
          ? people.single
          : null;
      if (person == null) return null;
      return change(
        emergency
            ? CaregiverSetting.emergencyAlerts
            : CaregiverSetting.safeZoneAlerts,
        onOff(),
        person.linkId,
      );
    }

    // "Hi Po".
    if (any(const ['hi po', 'hey po', 'wake word']) && (on || off)) {
      return change(CaregiverSetting.wakeWord, onOff());
    }
    // Reading answers aloud.
    if (any(const [
      'read aloud',
      'reading aloud',
      'read the answers',
      'read answers',
      'read out',
      'speak the answers',
      'speak answers',
      'bacakan',
      'baca kuat',
    ])) {
      return change(CaregiverSetting.readAloud, onOff());
    }
    // Doing what is asked, or buttons only.
    if (any(const ['do what i ask', 'let it do', 'act for me'])) {
      return change(CaregiverSetting.assistantActs, onOff());
    }
    if (any(const ['only buttons', 'buttons only', 'just buttons'])) {
      return change(CaregiverSetting.assistantActs, 'off');
    }
    // High contrast.
    if (any(const ['high contrast', 'contrast', 'kontras'])) {
      return change(CaregiverSetting.highContrast, onOff());
    }
    // Language.
    if (any(const ['malay', 'bahasa melayu', 'melayu', ' bm'])) {
      return change(CaregiverSetting.language, 'ms');
    }
    if (any(const ['english', 'bahasa inggeris', 'inggeris'])) {
      return change(CaregiverSetting.language, 'en');
    }
    // Speaking speed.
    final speaking = any(const [
      'speak',
      'talk',
      'voice',
      'speed',
      'speaking',
      'reading',
      'cakap',
      'suara',
      'bercakap',
    ]);
    if (speaking) {
      if (any(const ['slower', 'slow', 'slowly', 'perlahan', 'lambat'])) {
        return change(CaregiverSetting.speechRate, 'slow');
      }
      if (any(const ['faster', 'fast', 'quicker', 'laju', 'cepat'])) {
        return change(CaregiverSetting.speechRate, 'fast');
      }
      if (any(const ['normal', 'biasa'])) {
        return change(CaregiverSetting.speechRate, 'normal');
      }
    }
    // Text size, a step at a time.
    final aboutText = any(const [
      'text',
      'font',
      'words',
      'letters',
      'writing',
      'tulisan',
      'huruf',
      'teks',
    ]);
    if (aboutText) {
      const sizes = ['standard', 'large', 'extraLarge'];
      final now = sizes.indexOf(
        current(CaregiverSetting.textSize, null) ?? 'standard',
      );
      if (any(const ['biggest', 'largest', 'extra large', 'paling besar'])) {
        return change(CaregiverSetting.textSize, 'extraLarge');
      }
      if (any(const [
        'bigger',
        'larger',
        'big',
        'large',
        'besar',
        'besarkan',
      ])) {
        return change(CaregiverSetting.textSize, sizes[(now + 1).clamp(0, 2)]);
      }
      if (any(const ['smaller', 'small', 'kecil', 'kecilkan'])) {
        return change(CaregiverSetting.textSize, sizes[(now - 1).clamp(0, 2)]);
      }
      if (any(const ['normal', 'standard', 'biasa'])) {
        return change(CaregiverSetting.textSize, 'standard');
      }
    }
    return null;
  }
}
