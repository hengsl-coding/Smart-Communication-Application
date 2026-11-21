import 'package:flutter/foundation.dart';

import '../../../External_services/Gemini/gemini.dart';

/// Turns a recorded voice message into text with Gemini ("Convert to
/// text" when holding to talk). The phone cannot record a voice message
/// and run its own speech recognition at the same time, so the finished
/// recording is written out instead.
///
/// The words are written in the language spoken (English, Malay, Chinese
/// or a mix), never translated, so the user can check them before sending.
class VoiceTranscriptionService {
  VoiceTranscriptionService(this._gemini);

  /// A gateway suited to waiting with the message bar: the fast model
  /// first and a short wait.
  factory VoiceTranscriptionService.standard({List<String>? apiKeys}) =>
      VoiceTranscriptionService(
        GeminiExternal(
          apiKeys: apiKeys,
          models: const ['gemini-flash-lite-latest', 'gemini-flash-latest'],
          timeout: const Duration(seconds: 20),
          maxAttempts: 3,
        ),
      );

  final GeminiExternal _gemini;

  bool get isAvailable => _gemini.isConfigured;

  static const String _system =
      'You write down exactly what is said in a short voice message from '
      'an older person in Malaysia to a family member. Write the words in '
      'the language they were spoken (English, Malay, Chinese or a mix); '
      'do not translate, summarise or answer them. Add normal punctuation. '
      'Leave out filler sounds such as "umm". If nothing can be heard, '
      'return an empty text.';

  static const Map<String, Object?> _schema = {
    'type': 'object',
    'properties': {
      'text': {'type': 'string', 'description': 'The words spoken.'},
    },
    'required': ['text'],
  };

  /// The words in [recording] (AAC in an .m4a file); an empty string when
  /// nothing was said, `null` when Gemini could not be reached.
  Future<String?> transcribe(Uint8List recording) async {
    if (!isAvailable || recording.isEmpty) return null;
    // .m4a is AAC in an MP4 box: Gemini takes it as AAC, and as MP4 audio
    // if that is refused.
    for (final mimeType in const ['audio/aac', 'audio/mp4']) {
      try {
        final answer = await _gemini.generateJson(
          system: _system,
          prompt: 'Write down what is said in this voice message.',
          schema: _schema,
          media: (mimeType: mimeType, bytes: recording),
        );
        return (answer['text'] as String? ?? '').trim();
      } on GeminiException catch (e) {
        debugPrint('Voice not converted ($mimeType): $e');
        // Only a refused request is worth asking again another way.
        if (!e.message.contains('HTTP 400')) return null;
      }
    }
    return null;
  }
}
