import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Gateway to the lock-screen setting of the app's window (MainActivity).
/// An alarm reminder opens over the lock screen; once its screen closes,
/// [release] puts the app back behind the lock, so nothing else in the
/// app (chats, contacts) can be seen without unlocking the phone.
class LockScreenExternal {
  const LockScreenExternal();

  static const _channel = MethodChannel('smart_communication/lock_screen');

  Future<void> release() async {
    try {
      await _channel.invokeMethod<void>('release');
    } on MissingPluginException {
      // Tests and platforms without the channel: nothing to release.
    } catch (e) {
      debugPrint('Lock screen not released: $e');
    }
  }
}
