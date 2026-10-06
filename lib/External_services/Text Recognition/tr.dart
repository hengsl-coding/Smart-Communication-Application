import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Gateway to on-device text recognition (Google ML Kit, Latin script, so
/// English and Bahasa Melayu). Runs offline and free of charge.
class TextRecognitionExternal {
  TextRecognizer? _recognizer;

  /// The text read from the image at [path].
  Future<String> recogniseImage(String path) async {
    final recognizer = _recognizer ??= TextRecognizer();
    final result = await recognizer.processImage(InputImage.fromFilePath(path));
    return result.text;
  }

  Future<void> close() async => _recognizer?.close();
}
