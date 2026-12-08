import '../../../External_services/Lock Screen/lock_screen.dart';

/// Puts the app back behind the lock screen once an alarm reminder that
/// opened over it has closed.
class LockScreenService {
  const LockScreenService([this._external = const LockScreenExternal()]);

  final LockScreenExternal _external;

  Future<void> release() => _external.release();
}
