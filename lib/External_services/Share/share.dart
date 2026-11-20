import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Gateway to the phone's share sheet (share_plus): send a message's text,
/// photo or file to another app, or save it to the phone's files.
class ShareExternal {
  Future<void> shareText(String text) =>
      SharePlus.instance.share(ShareParams(text: text));

  Future<void> shareFile(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  }) => SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: mimeType)],
      fileNameOverrides: [name],
    ),
  );
}
