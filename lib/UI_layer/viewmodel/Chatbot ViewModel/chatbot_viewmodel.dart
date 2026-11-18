import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Chatbot Repository/chatbot_record.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../Contact Management ViewModel/contact_list_viewmodel.dart';
import '../Voice Assistance ViewModel/voice_assistance_viewmodel.dart';

export '../../../Data_layer/repository/Chatbot Repository/chatbot_record.dart';

/// Well-being chatbot (Heng Siang Lun, UC-03, Figure 4.5.7): the signed-in
/// user's conversation, replies read aloud when the profile asks for it
/// (FR3.5), and a call to the primary trusted contact when the reply
/// suggests one (FR3.7).
class ChatbotViewModel extends ChangeNotifier {
  ChatbotViewModel({
    required this._repository,
    required this._contacts,
    required this._voice,
    required this._userId,
    required this._languageCode,
    required this._name,
    required this._repliesAloud,
  });

  final ChatbotRepository _repository;
  final ContactListViewModel _contacts;
  final VoiceAssistanceViewModel _voice;
  final String? Function() _userId;
  final String Function() _languageCode;
  final String? Function() _name;
  final bool Function() _repliesAloud;

  bool _isBusy = false;

  bool get isBusy => _isBusy;

  /// The conversation, oldest first.
  List<ChatbotRecord> get messages {
    final userId = _userId();
    return userId == null ? const [] : _repository.historyFor(userId);
  }

  ChatbotRecord? get latest {
    final all = messages;
    return all.isEmpty ? null : all.last;
  }

  /// The person suggested in M3 (the primary trusted contact), if any.
  TrustedContact? get suggestedContact => _contacts.primaryContact;

  /// Whether [text] sounds like distress or an emergency (the chatbot's
  /// safeguards then answer it, never the feedback form).
  bool soundsDistressed(String text) =>
      switch (_repository.engine.emotionOf(text)) {
        ChatbotEmotion.distressed || ChatbotEmotion.physicalEmergency => true,
        _ => false,
      };

  /// Sends [opening] (what the user told the voice assistant) when it
  /// expresses a feeling, so the chatbot answers it straight away.
  Future<void> open({String? opening}) async {
    if (opening != null &&
        _repository.engine.emotionOf(opening) != ChatbotEmotion.none) {
      await send(opening);
    }
  }

  /// Answers [text] (FR3.1 – FR3.8). Returns `null` for an empty message
  /// or when nobody is signed in.
  ///
  /// [aiReply] is Gemini's reply (see `ChatbotRepository.withAiReply` for
  /// when it is used); [aiDistress] is whether Gemini noticed distress.
  Future<ChatbotRecord?> send(
    String text, {
    String? aiReply,
    bool aiDistress = false,
  }) async {
    final userId = _userId();
    if (text.trim().isEmpty || userId == null || _isBusy) return null;
    _isBusy = true;
    notifyListeners();
    try {
      final record = await _repository.send(
        text,
        userId: userId,
        languageCode: _languageCode(),
        name: _name(),
        aiReply: aiReply,
        aiDistress: aiDistress,
      );
      // Distress replies are always spoken: they must not be missed.
      if (_repliesAloud() || record.reply.distressDetected) {
        _voice.speak(record.reply.text);
      }
      return record;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  /// Calls the primary trusted contact (M3). `false` when there is none or
  /// the dialler could not open.
  Future<bool> callSuggestedContact() async {
    final contact = suggestedContact;
    if (contact == null) return false;
    return _contacts.call(contact);
  }

  Future<void> clearHistory() async {
    final userId = _userId();
    if (userId == null) return;
    await _repository.clearHistory(userId);
    notifyListeners();
  }
}
