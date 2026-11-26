/// Intent categories (Heng Siang Lun, Chapter 3 §3.1.3 algorithm 3).
/// SAFE_ZONE and VOICE_ASSISTANCE are added for the Safe-Zone and speech
/// controls of the agreed action table (Siah Soon Kang, Table 3.1.6.1).
enum IntentCategory {
  communication('COMMUNICATION_INTENT'),
  readMessage('READ_MESSAGE_INTENT'),
  readNotification('READ_NOTIFICATION_INTENT'),
  reminder('REMINDER_INTENT'),
  emergency('EMERGENCY_INTENT'),
  safeZone('SAFE_ZONE_INTENT'),
  voiceAssistance('VOICE_ASSISTANCE_INTENT'),
  scamCheck('SCAM_CHECK_INTENT'),
  chatbot('CHATBOT_INTENT'),
  profileUpdate('PROFILE_UPDATE_INTENT'),

  /// Health readings, sleep, check-in and the health summary (Siah Soon
  /// Kang's Health & Well-Being Monitoring module).
  health('HEALTH_INTENT'),
  unknown('UNKNOWN_INTENT');

  const IntentCategory(this.code);

  final String code;
}

/// Action codes routed inside the AI subsystem itself (Table 3.2); the
/// others go to the Voice-Assisted Communication and Safety Support
/// subsystem.
abstract final class AssistantAction {
  static const checkScamMessage = 'CHECK_SCAM_MESSAGE';
  static const openChatbot = 'OPEN_CHATBOT';
  static const openProfileSetting = 'OPEN_PROFILE_SETTING';
  static const askRepeatCommand = 'ASK_REPEAT_COMMAND';

  /// Turns listening for "Hi Po" on or off.
  static const wakeWordOn = 'WAKE_WORD_ON';
  static const wakeWordOff = 'WAKE_WORD_OFF';

  /// Opens the feedback form (a complaint about the app or the assistant).
  static const openFeedback = 'OPEN_FEEDBACK';

  static const all = {
    checkScamMessage,
    openChatbot,
    openProfileSetting,
    wakeWordOn,
    wakeWordOff,
    openFeedback,
  };
}

/// One intent rule (the `IntentRule` entity, `intent_rules` collection):
/// keyword phrases in English and Bahasa Melayu that point to an action.
///
/// Scoring: each matching phrase adds its number of words, so longer, more
/// specific phrases outweigh single words; the total is multiplied by
/// [weight]. The highest score wins; [priority] breaks ties (lower first).
class IntentRule {
  const IntentRule({
    required this.id,
    required this.category,
    required this.actionCode,
    required this.phrases,
    this.weight = 1,
    this.priority = 50,
    this.fixedParameters = const {},
    this.requiresConfirmation = false,
  });

  final String id;
  final IntentCategory category;
  final String actionCode;
  final List<String> phrases;
  final double weight;
  final int priority;
  final Map<String, String> fixedParameters;

  /// Safety-critical actions are confirmed before they run (FR6.4).
  final bool requiresConfirmation;

  Map<String, dynamic> toMap() => {
    'ruleId': id,
    'intentCategory': category.code,
    'actionCode': actionCode,
    'phrases': phrases,
    'weight': weight,
    'priority': priority,
    'fixedParameters': fixedParameters,
    'requiresConfirmation': requiresConfirmation,
  };
}

/// The default intent rules. Emergency phrases carry double weight so that,
/// for example, "call for help" is treated as an emergency, not a call.
abstract final class DefaultIntentRules {
  static const List<IntentRule> rules = [
    IntentRule(
      id: 'emergency',
      category: IntentCategory.emergency,
      actionCode: 'TRIGGER_EMERGENCY',
      weight: 2,
      priority: 1,
      requiresConfirmation: true,
      phrases: [
        'help',
        'help me',
        'emergency',
        'sos',
        'i fell',
        'i have fallen',
        'i fell down',
        'ambulance',
        'tolong',
        'tolong saya',
        'kecemasan',
        'bantuan',
        'saya jatuh',
        'panggil ambulans',
      ],
    ),
    IntentRule(
      id: 'stop-speaking',
      category: IntentCategory.voiceAssistance,
      actionCode: 'STOP_SPEAKING',
      priority: 5,
      phrases: [
        'stop',
        'stop talking',
        'stop speaking',
        'be quiet',
        'quiet',
        'berhenti',
        'berhenti bercakap',
        'diam',
      ],
    ),
    IntentRule(
      id: 'replay',
      category: IntentCategory.voiceAssistance,
      actionCode: 'REPLAY_SPEECH',
      priority: 6,
      phrases: [
        'repeat',
        'repeat that',
        'say again',
        'say that again',
        'again',
        'one more time',
        'pardon',
        'ulang',
        'ulang semula',
        'sekali lagi',
        'cakap semula',
      ],
    ),
    IntentRule(
      id: 'speech-slow',
      category: IntentCategory.voiceAssistance,
      actionCode: 'SET_SPEECH_RATE',
      fixedParameters: {'speechRate': 'slow'},
      priority: 7,
      phrases: [
        'slower',
        'slowly',
        'speak slower',
        'too fast',
        'perlahan',
        'cakap perlahan',
        'lambat',
        'perlahan sikit',
      ],
    ),
    IntentRule(
      id: 'speech-fast',
      category: IntentCategory.voiceAssistance,
      actionCode: 'SET_SPEECH_RATE',
      fixedParameters: {'speechRate': 'fast'},
      priority: 7,
      phrases: [
        'faster',
        'quicker',
        'speak faster',
        'too slow',
        'laju',
        'cepat',
        'cakap laju',
        'cakap cepat',
      ],
    ),
    IntentRule(
      id: 'speech-normal',
      category: IntentCategory.voiceAssistance,
      actionCode: 'SET_SPEECH_RATE',
      fixedParameters: {'speechRate': 'normal'},
      priority: 7,
      phrases: ['normal speed', 'normal speaking speed', 'kelajuan biasa'],
    ),
    IntentRule(
      id: 'create-reminder',
      category: IntentCategory.reminder,
      actionCode: 'CREATE_REMINDER',
      priority: 10,
      phrases: [
        'remind me',
        'remind me to',
        'set a reminder',
        'add a reminder',
        'new reminder',
        'create reminder',
        'ingatkan saya',
        'tetapkan peringatan',
        'tambah peringatan',
        'peringatan baharu',
      ],
    ),
    IntentRule(
      id: 'read-reminder',
      category: IntentCategory.reminder,
      actionCode: 'READ_REMINDER',
      priority: 11,
      phrases: [
        'next reminder',
        'read my reminder',
        'read reminder',
        'what is my reminder',
        'what is my next reminder',
        'when is my medicine',
        'peringatan seterusnya',
        'baca peringatan',
        'apa peringatan saya',
        'bila ubat saya',
      ],
    ),
    IntentRule(
      id: 'open-reminders',
      category: IntentCategory.reminder,
      actionCode: 'OPEN_REMINDERS',
      priority: 12,
      phrases: [
        'reminders',
        'reminder',
        'my reminders',
        'open reminders',
        'reminder list',
        'medicine list',
        'medication',
        'peringatan',
        'senarai peringatan',
        'buka peringatan',
        'senarai ubat',
      ],
    ),
    IntentRule(
      id: 'open-safe-zone',
      category: IntentCategory.safeZone,
      actionCode: 'OPEN_SAFE_ZONE',
      priority: 14,
      phrases: [
        'open safe zone',
        'safe zone settings',
        'change safe zone',
        'edit safe zone',
        'buka zon selamat',
        'tetapan zon selamat',
      ],
    ),
    IntentRule(
      id: 'check-safe-zone',
      category: IntentCategory.safeZone,
      actionCode: 'CHECK_SAFE_ZONE',
      priority: 15,
      phrases: [
        'safe zone',
        'am i safe',
        'where am i',
        'am i at home',
        'am i inside',
        'zon selamat',
        'di mana saya',
        'saya di mana',
        'adakah saya selamat',
      ],
    ),
    IntentRule(
      id: 'read-contact-name',
      category: IntentCategory.communication,
      actionCode: 'READ_CONTACT_NAME',
      priority: 19,
      phrases: [
        'read contact name',
        'read contact',
        'say contact name',
        'who is my contact',
        'baca nama kenalan',
        'baca kenalan',
      ],
    ),
    IntentRule(
      id: 'call-contact',
      category: IntentCategory.communication,
      actionCode: 'CALL_CONTACT',
      priority: 20,
      phrases: [
        'call',
        'phone',
        'ring',
        'dial',
        'call my',
        'telefon',
        'hubungi',
        'panggil',
        'call ke',
        'telefon kepada',
      ],
    ),
    IntentRule(
      id: 'open-contacts',
      category: IntentCategory.communication,
      actionCode: 'OPEN_CONTACTS',
      priority: 21,
      phrases: [
        'contacts',
        'contact',
        'my contacts',
        'open contacts',
        'contact list',
        'kenalan',
        'senarai kenalan',
        'buka kenalan',
      ],
    ),
    IntentRule(
      id: 'read-message',
      category: IntentCategory.readMessage,
      actionCode: 'READ_MESSAGE',
      priority: 25,
      phrases: [
        'read message',
        'read my message',
        'read messages',
        'read my messages',
        'new message',
        'baca mesej',
        'mesej baharu',
      ],
    ),
    IntentRule(
      id: 'read-notification',
      category: IntentCategory.readNotification,
      actionCode: 'READ_NOTIFICATION',
      priority: 26,
      phrases: [
        'read notification',
        'read my notifications',
        'read notifications',
        'baca pemberitahuan',
        'pemberitahuan',
      ],
    ),
    IntentRule(
      id: 'check-scam',
      category: IntentCategory.scamCheck,
      actionCode: AssistantAction.checkScamMessage,
      priority: 30,
      phrases: [
        'scam',
        'is this a scam',
        'check scam',
        'check message',
        'check this message',
        'suspicious',
        'suspicious message',
        'fraud',
        'penipuan',
        'scam ke',
        'semak mesej',
        'mesej mencurigakan',
      ],
    ),
    IntentRule(
      id: 'open-chatbot',
      category: IntentCategory.chatbot,
      actionCode: AssistantAction.openChatbot,
      priority: 35,
      phrases: [
        'chat',
        'talk to me',
        'i want to talk',
        'i feel lonely',
        'i am lonely',
        "i'm lonely",
        'i feel sad',
        'i am sad',
        'lonely',
        'chatbot',
        'sembang',
        'berbual',
        'saya sunyi',
        'saya sedih',
        'nak berbual',
      ],
    ),
    // "Hi Po" on or off from the assistant. Double weight, so "stop hi po"
    // is not taken for "stop" (stop speaking). "hipo" and "hi poo" are
    // common ways of typing it.
    IntentRule(
      id: 'wake-word-on',
      category: IntentCategory.profileUpdate,
      actionCode: AssistantAction.wakeWordOn,
      weight: 2,
      priority: 4,
      phrases: [
        'turn on hi po',
        'switch on hi po',
        'open hi po',
        'enable hi po',
        'start hi po',
        'hi po on',
        'listen for hi po',
        'turn on hipo',
        'open hipo',
        'turn on hi poo',
        'open hi poo',
        'buka hi po',
        'hidupkan hi po',
        'aktifkan hi po',
        'pasang hi po',
      ],
    ),
    IntentRule(
      id: 'wake-word-off',
      category: IntentCategory.profileUpdate,
      actionCode: AssistantAction.wakeWordOff,
      weight: 2,
      priority: 4,
      phrases: [
        'turn off hi po',
        'switch off hi po',
        'close hi po',
        'disable hi po',
        'stop hi po',
        'hi po off',
        'stop listening for hi po',
        'turn off hipo',
        'close hipo',
        'turn off hi poo',
        'close hi poo',
        'tutup hi po',
        'matikan hi po',
        'nyahaktifkan hi po',
        'berhenti hi po',
      ],
    ),
    // ---- Health & Well-Being, Medication, Emergency, Caregiver ----------
    // A reading needs a number ("my blood pressure is 130 over 85"); the
    // same words without one ask for the health summary instead (see
    // IntentRecognizer).
    IntentRule(
      id: 'log-health-reading',
      category: IntentCategory.health,
      actionCode: 'LOG_HEALTH_READING',
      // Half weight: "remind me to check my blood pressure" stays a
      // reminder.
      weight: 0.5,
      priority: 9,
      phrases: [
        'blood pressure',
        'my blood pressure',
        'pressure is',
        'bp',
        'heart rate',
        'my heart rate',
        'pulse',
        'my pulse',
        'blood sugar',
        'my sugar',
        'sugar level',
        'glucose',
        'my weight',
        'i weigh',
        'weight is',
        'oxygen',
        'oxygen level',
        'spo2',
        'record my',
        'log my',
        'tekanan darah',
        'kadar jantung',
        'denyutan jantung',
        'nadi',
        'gula darah',
        'gula dalam darah',
        'paras gula',
        'berat saya',
        'berat badan',
        'oksigen',
        'catat',
        'rekod bacaan',
      ],
    ),
    IntentRule(
      id: 'log-sleep',
      category: IntentCategory.health,
      actionCode: 'LOG_SLEEP',
      priority: 9,
      phrases: [
        'i slept',
        'slept for',
        'hours of sleep',
        'hours sleep',
        'saya tidur',
        'tidur selama',
        'jam tidur',
      ],
    ),
    IntentRule(
      id: 'health-summary',
      category: IntentCategory.health,
      actionCode: 'READ_HEALTH_SUMMARY',
      priority: 13,
      phrases: [
        'how is my health',
        'my health',
        'health summary',
        'how many steps',
        'my steps',
        'how did i sleep',
        'kesihatan saya',
        'ringkasan kesihatan',
        'berapa langkah',
        'langkah saya',
      ],
    ),
    IntentRule(
      id: 'open-health',
      category: IntentCategory.health,
      actionCode: 'OPEN_HEALTH',
      priority: 16,
      phrases: [
        'open health',
        'health page',
        'show my health',
        'health',
        'buka kesihatan',
        'kesihatan',
      ],
    ),
    IntentRule(
      id: 'daily-check-in',
      category: IntentCategory.health,
      actionCode: 'DAILY_CHECK_IN',
      priority: 8,
      phrases: [
        'check in',
        'daily check in',
        'i am ok today',
        'i am fine today',
        'i am okay today',
        'saya ok hari ini',
        'saya sihat hari ini',
        'daftar masuk',
      ],
    ),
    // "I am OK" with no emergency on is a check-in (see
    // VoiceCommandViewModel).
    IntentRule(
      id: 'cancel-emergency',
      category: IntentCategory.emergency,
      actionCode: 'CANCEL_EMERGENCY',
      priority: 2,
      phrases: [
        'cancel emergency',
        'cancel sos',
        'stop sos',
        'stop alarm',
        'i am safe',
        'i am ok',
        'i am okay',
        'false alarm',
        'batal kecemasan',
        'batalkan sos',
        'saya selamat',
        'saya ok',
      ],
    ),
    IntentRule(
      id: 'mark-reminder-done',
      category: IntentCategory.reminder,
      actionCode: 'MARK_REMINDER_DONE',
      priority: 9,
      phrases: [
        'i took my',
        'i have taken my',
        'i took the',
        'taken my medicine',
        'already taken',
        'already took',
        'i have done',
        'mark done',
        'mark as done',
        'sudah makan ubat',
        'dah makan ubat',
        'sudah ambil ubat',
        'dah ambil ubat',
        'sudah siap',
        'dah siap',
      ],
    ),
    IntentRule(
      id: 'read-daily-plan',
      category: IntentCategory.reminder,
      actionCode: 'READ_DAILY_PLAN',
      priority: 10,
      phrases: [
        'what do i have today',
        'my plan today',
        'plan for today',
        'today plan',
        'what is on today',
        'morning briefing',
        'rancangan hari ini',
        'jadual hari ini',
        'apa ada hari ini',
      ],
    ),
    IntentRule(
      id: 'send-message',
      category: IntentCategory.communication,
      actionCode: 'SEND_MESSAGE',
      priority: 18,
      phrases: [
        'send a message',
        'send message',
        'message my',
        'tell my',
        'text my',
        'hantar mesej',
        'beritahu',
        'mesej kepada',
      ],
    ),
    IntentRule(
      id: 'open-profile',
      category: IntentCategory.profileUpdate,
      actionCode: AssistantAction.openProfileSetting,
      priority: 40,
      phrases: [
        'profile',
        'my profile',
        'settings',
        'text size',
        'bigger text',
        'change language',
        'profil',
        'tetapan',
        'saiz teks',
        'tukar bahasa',
      ],
    ),
  ];
}
