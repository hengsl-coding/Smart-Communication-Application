import '../../../External_services/Speech Recognition/stt.dart';

export '../../../External_services/Speech Recognition/stt.dart'
    show SpeechEvent, SpeechFailure;

/// Speech-to-Text (Heng Siang Lun, Chapter 3 §3.1.3 algorithm 1, FR1.1 –
/// FR1.6): turns the elderly user's spoken command into text in the app
/// language.
class SpeechToTextService {
  final SpeechRecognitionExternal speechRecognitionExternal;

  SpeechToTextService(this.speechRecognitionExternal);

  static const Map<String, String> _locales = {'en': 'en_US', 'ms': 'ms_MY'};

  Stream<SpeechEvent> get events => speechRecognitionExternal.events;

  Future<bool> get hasPermission => speechRecognitionExternal.hasPermission;

  Future<bool> initialise() => speechRecognitionExternal.initialise();

  Future<void> listen(String languageCode) => speechRecognitionExternal.listen(
    localeId: _locales[languageCode] ?? 'en_US',
  );

  Future<void> stop() => speechRecognitionExternal.stop();

  Future<void> cancel() => speechRecognitionExternal.cancel();
}
