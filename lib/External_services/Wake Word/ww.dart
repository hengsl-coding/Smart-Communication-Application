import 'package:flutter/services.dart' show rootBundle;
import 'package:porcupine_flutter/porcupine_error.dart';
import 'package:porcupine_flutter/porcupine_manager.dart';

/// Picovoice settings. The AccessKey comes from \`secrets.json\` at build time
/// (\`--dart-define-from-file=secrets.json\`), like the Gemini key, so it is
/// never in the source code or Git. The "Hi Po" model is trained in the
/// Picovoice Console for Android and saved as [keywordAsset].
abstract final class WakeWordConfig {
  static const String accessKey = String.fromEnvironment(
    'PICOVOICE_ACCESS_KEY',
  );

  static const String keywordAsset = 'assets/wake_word/hi_po_android.ppn';
}

/// Gateway to the Picovoice Porcupine wake-word engine. It recognises only
/// "Hi Po", on the phone; no audio leaves the device. The engine is created
/// on first use, so tests and phones without it never load it.
class WakeWordExternal {
  PorcupineManager? _manager;

  /// Whether this build has the AccessKey and the trained "Hi Po" model.
  Future<bool> isConfigured() async {
    if (WakeWordConfig.accessKey.isEmpty) return false;
    try {
      await rootBundle.load(WakeWordConfig.keywordAsset);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Starts listening; [onWake] runs each time "Hi Po" is heard.
  Future<void> start(
    void Function() onWake, {
    void Function(String message)? onError,
  }) async {
    _manager ??= await PorcupineManager.fromKeywordPaths(
      WakeWordConfig.accessKey,
      [WakeWordConfig.keywordAsset],
      (_) => onWake(),
      errorCallback: (PorcupineException e) => onError?.call(e.message ?? ''),
    );
    await _manager!.start();
  }

  Future<void> stop() async => _manager?.stop();
}
