import '../../../External_services/Wake Word/ww.dart';

/// Listening for "Hi Po" (Picovoice Porcupine, on the phone). ViewModels
/// use this service instead of the gateway, like every other platform
/// feature.
class WakeWordService {
  const WakeWordService(this._external);

  final WakeWordExternal _external;

  /// Whether this build has the AccessKey and the "Hi Po" model.
  Future<bool> isConfigured() => _external.isConfigured();

  Future<void> start(
    void Function() onWake, {
    void Function(String message)? onError,
  }) => _external.start(onWake, onError: onError);

  Future<void> stop() => _external.stop();
}
