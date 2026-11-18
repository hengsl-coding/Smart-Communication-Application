import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Feedback Repository/feedback.dart';

export '../../../Data_layer/repository/Feedback Repository/feedback.dart';

/// Where the form starts when the AI chat opens it.
typedef FeedbackDraft = ({FeedbackTopic topic, String message});

/// The feedback form: a topic, a 1-5 rating and what to improve, sent to
/// the team. The last AI chat lines go with it only when the user ticks
/// the box.
class FeedbackViewModel extends ChangeNotifier {
  FeedbackViewModel({
    required this._repository,
    required this._userId,
    required this._role,
    required this._languageCode,
    this._recentChat = _noChat,
    this._clock = DateTime.now,
  });

  static List<String> _noChat() => const [];

  final FeedbackRepository _repository;
  final String? Function() _userId;
  final String Function() _role;
  final String Function() _languageCode;

  /// The latest AI chat lines ("You: ...", "Assistant: ..."), oldest first.
  final List<String> Function() _recentChat;
  final DateTime Function() _clock;

  /// At most this many chat lines are attached.
  static const int chatLines = 6;

  bool _sending = false;
  bool get isSending => _sending;

  /// What would be attached with "Include my last AI chat messages".
  List<String> get chatPreview {
    final all = _recentChat();
    return all.length > chatLines ? all.sublist(all.length - chatLines) : all;
  }

  /// A rating or a message is needed.
  static bool canSend({int? rating, required String message}) =>
      rating != null || message.trim().isNotEmpty;

  /// Sends the feedback; `false` when there is nothing to send or nobody is
  /// signed in.
  Future<bool> submit({
    required FeedbackTopic topic,
    int? rating,
    required String message,
    bool includeChat = false,
    FeedbackSource source = FeedbackSource.settings,
  }) async {
    final userId = _userId();
    final text = message.trim();
    if (userId == null || !canSend(rating: rating, message: text)) {
      return false;
    }
    _sending = true;
    notifyListeners();
    try {
      await _repository.submit(
        AppFeedback(
          feedbackId: _repository.newId(),
          userId: userId,
          role: _role(),
          topic: topic,
          rating: rating,
          message: text.length > FeedbackRepository.maxLength
              ? text.substring(0, FeedbackRepository.maxLength)
              : text,
          languageCode: _languageCode(),
          source: source,
          recentChat: includeChat ? chatPreview : const [],
          createdAt: _clock(),
        ),
      );
      return true;
    } finally {
      _sending = false;
      notifyListeners();
    }
  }
}
