import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Gateway to Android 16 "Live Updates" (android/.../LiveUpdates.kt): an
/// ongoing countdown notification the system can show in the status bar,
/// or in the phone's own island, also when the app is not open.
class LiveUpdatesExternal {
  static const _channel = MethodChannel('smart_communication/live_updates');

  /// Shows a countdown to [dueAt] from [startAt] (straight away if that has
  /// passed), replacing any earlier one. Ignored where unsupported.
  Future<void> schedule({
    required String title,
    required String text,
    required DateTime startAt,
    required DateTime dueAt,
  }) => _call('schedule', {
    'title': title,
    'text': text,
    'startAt': startAt.millisecondsSinceEpoch,
    'dueAt': dueAt.millisecondsSinceEpoch,
  });

  Future<void> cancel() => _call('cancel');

  Future<void> _call(String method, [Map<String, Object?>? arguments]) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // Tests and other platforms.
    } on PlatformException catch (e) {
      debugPrint('Live update failed: $e');
    }
  }
}
