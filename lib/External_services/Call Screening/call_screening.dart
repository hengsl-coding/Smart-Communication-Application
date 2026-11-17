import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A call the phone warned about.
typedef WarnedCall = ({String number, String kind, DateTime at});

/// What the phone allows for scam call warnings.
typedef CallScreeningStatus = ({bool supported, bool hasRole, bool enabled});

/// Gateway to Android call screening (android/.../ScamCallScreeningService
/// .kt): while the phone rings, a possible scam call gets a warning
/// notification. Calls are never blocked.
class CallScreeningExternal {
  static const _channel = MethodChannel('smart_communication/scam_calls');

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  Future<CallScreeningStatus> status() async {
    final map = await _call<Map<Object?, Object?>>('status');
    return (
      supported: map?['supported'] == true,
      hasRole: map?['hasRole'] == true,
      enabled: map?['enabled'] == true,
    );
  }

  /// Android's prompt to make this app the "caller ID & spam" app; `true`
  /// when the user allowed it.
  Future<bool> requestRole() async => await _call<bool>('requestRole') ?? false;

  /// Turns the warnings on or off, with the numbers that are trusted (no
  /// warning) or blocked, and the warning texts by kind
  /// (`title_blocked`, `title_hidden`, `title_overseas`, `title_unknown`,
  /// `body`).
  Future<void> configure({
    required bool enabled,
    required List<String> trusted,
    required List<String> blocked,
    required Map<String, String> texts,
  }) => _call<void>('configure', {
    'enabled': enabled,
    'trusted': trusted,
    'blocked': blocked,
    'texts': texts,
  });

  /// Warned calls, newest first.
  Future<List<WarnedCall>> recent() async {
    final list = await _call<List<Object?>>('recent') ?? const [];
    return [
      for (final item in list.whereType<Map<Object?, Object?>>())
        (
          number: item['number'] as String? ?? '',
          kind: item['kind'] as String? ?? 'unknown',
          at: DateTime.fromMillisecondsSinceEpoch(
            (item['at'] as num?)?.toInt() ?? 0,
          ),
        ),
    ];
  }

  Future<void> clearRecent() => _call<void>('clearRecent');

  Future<T?> _call<T>(String method, [Map<String, Object?>? arguments]) async {
    if (!_isAndroid) return null;
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null;
    } on FlutterError {
      return null;
    } on PlatformException catch (e) {
      debugPrint('Call screening: $e');
      return null;
    }
  }
}
