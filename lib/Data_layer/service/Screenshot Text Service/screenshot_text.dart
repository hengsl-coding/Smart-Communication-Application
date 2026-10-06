import 'package:flutter/foundation.dart';

import '../../../External_services/Image Picker/ip.dart';
import '../../../External_services/Text Recognition/tr.dart';

enum ScreenshotTextStatus { read, cancelled, unreadable, unavailable }

class ScreenshotText {
  const ScreenshotText(this.status, [this.text = '']);

  final ScreenshotTextStatus status;
  final String text;
}

/// Reads the text of a message screenshot the user picks (Heng Siang Lun,
/// UC-04 A1, FR04_11).
class ScreenshotTextService {
  ScreenshotTextService(this._picker, this._recognition);

  final ImagePickerExternal _picker;
  final TextRecognitionExternal _recognition;

  /// Fewer words than this cannot be analysed (M2).
  static const int minimumWords = 3;

  Future<ScreenshotText> pickAndRead() async {
    final String? path;
    try {
      path = await _picker.pickImagePath();
    } catch (e) {
      debugPrint('Image picker failed: $e');
      return const ScreenshotText(ScreenshotTextStatus.unavailable);
    }
    if (path == null) {
      return const ScreenshotText(ScreenshotTextStatus.cancelled);
    }
    try {
      final text = (await _recognition.recogniseImage(path)).trim();
      final words = text.split(RegExp(r'\s+')).where((w) => w.length > 1);
      return words.length < minimumWords
          ? ScreenshotText(ScreenshotTextStatus.unreadable, text)
          : ScreenshotText(ScreenshotTextStatus.read, text);
    } catch (e) {
      debugPrint('Text recognition failed: $e');
      return const ScreenshotText(ScreenshotTextStatus.unavailable);
    }
  }
}
