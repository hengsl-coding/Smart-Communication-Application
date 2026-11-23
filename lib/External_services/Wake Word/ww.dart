import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart'
    show AssetManifest, MethodChannel, PlatformException, rootBundle;
import 'package:vosk_flutter_service/vosk_flutter_service.dart';

/// The "Hi Po" settings for Vosk (open source, Apache 2.0): the small
/// English model shipped with the app, and the phrases it listens for.
abstract final class WakeWordConfig {
  static const String modelAsset =
      'assets/wake_word/vosk-model-small-en-us-0.15.zip';

  /// Vosk only recognises these; "[unk]" catches all other speech, so
  /// ordinary talk is not forced into "Hi Po". Similar-sounding spellings
  /// are included because the model may hear either.
  static const List<String> grammar = [
    'hi po',
    'hey po',
    'hi poe',
    'hey poe',
    '[unk]',
  ];

  static final RegExp _wakePhrase = RegExp(r'\b(hi|hey) (po|poe)\b');

  /// Whether Vosk's recognised [text] is the wake phrase.
  static bool isWakePhrase(String text) =>
      _wakePhrase.hasMatch(text.toLowerCase());
}

/// Gateway to Vosk for the wake word. Recognition runs on the phone with no
/// account or key, and no audio leaves the device. The model is unpacked and
/// the recogniser created on first use, so tests never load them.
class WakeWordExternal {
  SpeechService? _speech;
  Future<SpeechService>? _creating;
  StreamSubscription<String>? _results;
  void Function() _onWake = _nothing;

  static void _nothing() {}

  /// Whether the app includes the Vosk model.
  Future<bool> isConfigured() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      return manifest.listAssets().contains(WakeWordConfig.modelAsset);
    } catch (_) {
      return false;
    }
  }

  /// Starts listening; [onWake] runs each time "Hi Po" is heard.
  Future<void> start(
    void Function() onWake, {
    void Function(String message)? onError,
  }) async {
    _onWake = onWake;
    // One at a time: two starts at once must not both create it.
    final SpeechService speech;
    try {
      speech = _speech ??= await (_creating ??= _createSpeechService());
    } catch (_) {
      // Tried again next time (for example once the microphone is allowed).
      _creating = null;
      rethrow;
    }
    _results ??= speech.onResult().listen((json) {
      final decoded = jsonDecode(json);
      final text = decoded is Map ? decoded['text'] as String? ?? '' : '';
      if (WakeWordConfig.isWakePhrase(text)) _onWake();
    });
    await speech.start(onRecognitionError: (Object e) => onError?.call('$e'));
  }

  Future<void> stop() async => _speech?.stop();

  /// The Vosk plugin's channel (its Android listener answers on it).
  static const MethodChannel _channel = MethodChannel('vosk_flutter');

  static Future<SpeechService> _createSpeechService() async {
    final vosk = VoskFlutterPlugin.instance();
    final path = await ModelLoader().loadFromAssets(WakeWordConfig.modelAsset);
    final model = await vosk.createModel(path);
    final recognizer = await vosk.createRecognizer(
      model: model,
      sampleRate: 16000,
      grammar: WakeWordConfig.grammar,
    );
    try {
      return await vosk.initSpeechService(recognizer);
    } on PlatformException catch (e) {
      // Android keeps its listener when the app's Flutter side restarts
      // (it already listens for the same "Hi Po" grammar): use that one
      // instead of failing, or "Hi Po" would stop working.
      if (!'${e.message}'.contains('already exist')) rethrow;
      return SpeechService(_channel);
    }
  }
}
