import 'dart:typed_data';

import '../../../External_services/Share/share.dart';

/// Shares a message's text, photo or file through the phone's share sheet.
class ShareService {
  ShareService([ShareExternal? external])
    : _external = external ?? ShareExternal();

  final ShareExternal _external;

  Future<void> shareText(String text) => _external.shareText(text);

  Future<void> shareFile(
    Uint8List bytes, {
    required String name,
    required String mimeType,
  }) => _external.shareFile(bytes, name: name, mimeType: mimeType);
}
