import 'package:uuid/uuid.dart';

import '../../service/Local Database Service/local_database.dart';
import 'chatbot_engine.dart';

export 'chatbot_engine.dart';

/// One exchange with the chatbot (the `ChatbotRecord` entity).
class ChatbotRecord {
  const ChatbotRecord({
    required this.recordId,
    required this.userId,
    required this.userMessage,
    required this.reply,
    required this.languageCode,
    required this.createdAt,
    this.repliedBy = 'rules',
  });

  factory ChatbotRecord.fromMap(Map<String, dynamic> map) => ChatbotRecord(
    recordId: map['recordId'] as String,
    userId: map['userId'] as String,
    userMessage: map['userMessage'] as String? ?? '',
    reply: ChatbotReply(
      category: ChatbotCategory.values.firstWhere(
        (c) => c.code == map['category'],
        orElse: () => ChatbotCategory.normalConversation,
      ),
      emotion: ChatbotEmotion.values.firstWhere(
        (e) => e.name == map['detectedEmotion'],
        orElse: () => ChatbotEmotion.none,
      ),
      text: map['chatbotResponse'] as String? ?? '',
      suggestContact: map['suggestContact'] as bool? ?? false,
      showSupportLines: map['showSupportLines'] as bool? ?? false,
      suggestSos: map['suggestSos'] as bool? ?? false,
    ),
    languageCode: map['languageCode'] as String? ?? 'en',
    createdAt:
        DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime(2000),
    repliedBy: map['repliedBy'] as String? ?? 'rules',
  );

  final String recordId;
  final String userId;
  final String userMessage;
  final ChatbotReply reply;
  final String languageCode;
  final DateTime createdAt;

  /// `rules` (the response templates) or `gemini`.
  final String repliedBy;

  Map<String, dynamic> toMap() => {
    'recordId': recordId,
    'userId': userId,
    'userMessage': userMessage,
    'chatbotResponse': reply.text,
    'category': reply.category.code,
    'detectedEmotion': reply.emotion.name,
    'distressDetected': reply.distressDetected,
    'suggestContact': reply.suggestContact,
    'showSupportLines': reply.showSupportLines,
    'suggestSos': reply.suggestSos,
    'languageCode': languageCode,
    'createdAt': createdAt.toIso8601String(),
    'repliedBy': repliedBy,
  };
}

/// Well-being chatbot conversations (Heng Siang Lun, UC-03, FR3.1 – FR3.8):
/// answers a message with [ChatbotEngine] and stores a [ChatbotRecord] for
/// it (FR3.6). Records stay on the phone and sync to
/// `users/{uid}/chatbot_records`.
class ChatbotRepository {
  ChatbotRepository(
    this.localDatabaseService, {
    ChatbotEngine? engine,
    this._uuid = const Uuid(),
    this._clock = DateTime.now,
  }) : engine = engine ?? ChatbotEngine();

  final LocalDatabaseService localDatabaseService;
  final ChatbotEngine engine;
  final Uuid _uuid;
  final DateTime Function() _clock;

  static const String collection = 'chatbot_records';

  /// Most records kept per user on the phone.
  static const int _maxRecords = 200;

  /// Answers [message] and records the exchange.
  Future<ChatbotRecord> send(
    String message, {
    required String userId,
    required String languageCode,
    String? name,
    String? aiReply,
    bool aiDistress = false,
  }) async {
    final turn = localDatabaseService
        .getCollection(collection)
        .where((r) => r['userId'] == userId)
        .length;
    final rules = engine.reply(
      message,
      languageCode: languageCode,
      name: name,
      turn: turn,
    );
    final reply = withAiReply(rules, aiReply, aiDistress: aiDistress);
    final record = ChatbotRecord(
      recordId: _uuid.v4(),
      userId: userId,
      userMessage: message.trim(),
      reply: reply,
      languageCode: languageCode,
      createdAt: _clock(),
      repliedBy: identical(reply, rules) ? 'rules' : 'gemini',
    );
    final all = localDatabaseService.getCollection(collection);
    final mine = all.where((r) => r['userId'] == userId).toList();
    final dropped = mine.length >= _maxRecords
        ? {
            for (final r in mine.take(mine.length - _maxRecords + 1))
              r['recordId'],
          }
        : const <Object?>{};
    await localDatabaseService.setCollection(collection, [
      for (final r in all)
        if (!dropped.contains(r['recordId'])) r,
      record.toMap(),
    ]);
    return record;
  }

  /// The reply to give when Gemini wrote [aiReply]. The rule-based
  /// safeguards come first: distress, a described emergency and requests
  /// for medical, legal or money advice keep their prepared replies (with
  /// the support lines and SOS). When only Gemini noticed distress
  /// ([aiDistress]), its reply is shown with the support lines and the
  /// offer to call a trusted person.
  static ChatbotReply withAiReply(
    ChatbotReply rules,
    String? aiReply, {
    bool aiDistress = false,
  }) {
    final text = aiReply?.trim() ?? '';
    if (text.isEmpty ||
        rules.distressDetected ||
        rules.category == ChatbotCategory.unsupportedRequest) {
      return rules;
    }
    if (aiDistress) {
      return ChatbotReply(
        category: ChatbotCategory.caregiverContactSuggestion,
        emotion: ChatbotEmotion.distressed,
        text: text,
        suggestContact: true,
        showSupportLines: true,
      );
    }
    return ChatbotReply(
      category: rules.category,
      emotion: rules.emotion,
      text: text,
      suggestContact: rules.suggestContact,
      showSupportLines: rules.showSupportLines,
      suggestSos: rules.suggestSos,
    );
  }

  /// The user's conversation, oldest first.
  /// [historyFor] now and after every change.
  Stream<List<ChatbotRecord>> watchHistory(String userId) async* {
    yield historyFor(userId);
    yield* localDatabaseService
        .collectionChanges(collection)
        .map((_) => historyFor(userId));
  }

  List<ChatbotRecord> historyFor(String userId) => [
    for (final r in localDatabaseService.getCollection(collection))
      if (r['userId'] == userId) ChatbotRecord.fromMap(r),
  ];

  /// Clears the user's conversation (also from the cloud via sync).
  Future<void> clearHistory(String userId) =>
      localDatabaseService.setCollection(collection, [
        for (final r in localDatabaseService.getCollection(collection))
          if (r['userId'] != userId) r,
      ]);
}
