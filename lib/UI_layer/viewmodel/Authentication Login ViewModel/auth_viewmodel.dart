import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/User Repository/user.dart';
import '../../../Data_layer/repository/User Repository/user_account.dart';

export '../../../Data_layer/repository/User Repository/user.dart'
    show CodePurpose;

/// Session state for the whole app: who is signed in and their role, which
/// drives role-based navigation in `AppGate`.
class AuthenticationViewModel extends ChangeNotifier {
  final UserRepository _userRepository;

  AuthenticationViewModel(this._userRepository);

  UserAccount? _currentUser;
  bool _isInitialising = true;
  bool _isLoading = false;
  AuthError? _error;
  bool _hasUnexpectedError = false;

  UserAccount? get currentUser => _currentUser;

  /// [currentUser] once no emailed code is pending: only then does the app
  /// sync the account's data to this phone.
  UserAccount? get activeUser => pendingCode == null ? _currentUser : null;

  /// An emailed code the signed-in user must enter before using the app:
  /// [CodePurpose.register] proves a new account's email address and
  /// [CodePurpose.device] is the first sign-in on this phone. `null` when
  /// none is needed.
  CodePurpose? get pendingCode => _currentUser == null ? null : _pendingCode;
  CodePurpose? _pendingCode;

  /// A new code can be asked for this long after the last.
  static const Duration resendWait = Duration(seconds: 60);
  DateTime? _codeSentAt;

  /// Seconds before "Send a new code" works again (0 when it does).
  int get resendSecondsLeft {
    final sent = _codeSentAt;
    if (sent == null) return 0;
    final left = resendWait - DateTime.now().difference(sent);
    return left.isNegative ? 0 : left.inSeconds + 1;
  }

  /// Checks the code for [pendingCode]; on success the app opens.
  Future<bool> confirmCode(String code) async {
    final purpose = pendingCode;
    if (purpose == null) return true;
    final ok = await _runWithoutAccount(
      () => _userRepository.confirmCode(purpose, code),
    );
    if (ok) {
      _pendingCode = null;
      _codeSentAt = null;
      notifyListeners();
    }
    return ok;
  }

  /// Emails a new code for [pendingCode]; `false` while [resendWait] has
  /// not passed or it could not be sent ([error] says why).
  Future<bool> resendCode() async {
    final purpose = pendingCode;
    if (purpose == null || resendSecondsLeft > 0) return false;
    return _runWithoutAccount(() => _sendCode(purpose));
  }

  /// With [first], a code sent moments ago (e.g. before the app restarted)
  /// is not an error: it still works.
  Future<void> _sendCode(
    CodePurpose purpose, {
    String email = '',
    bool first = false,
  }) async {
    try {
      await _userRepository.sendCode(purpose, email: email);
    } on AuthException catch (e) {
      if (!first || e.error != AuthError.tooSoon) rethrow;
    }
    _codeSentAt = DateTime.now();
  }

  /// Asks for [purpose] and emails its first code; a failed send is shown
  /// on the code screen, where "Send a new code" tries again.
  Future<void> _startCode(CodePurpose purpose) async {
    _pendingCode = purpose;
    _codeSentAt = null;
    notifyListeners();
    try {
      await _sendCode(purpose, first: true);
    } on AuthException catch (e) {
      _error = e.error;
    } on Exception {
      _hasUnexpectedError = true;
    }
    notifyListeners();
  }

  /// The code the signed-in account still needs on this phone, if any.
  /// Offline, a phone that cannot check is let in (it holds no data of the
  /// account until it is online, when the check runs again).
  Future<CodePurpose?> _codeNeeded({required bool failOffline}) async {
    if (!_userRepository.isEmailVerified) return CodePurpose.register;
    try {
      return await _userRepository.isDeviceTrusted()
          ? null
          : CodePurpose.device;
    } on Exception {
      if (failOffline) rethrow;
      return null;
    }
  }

  bool get isInitialising => _isInitialising;
  bool get isLoading => _isLoading;
  AuthError? get error => _error;
  bool get hasUnexpectedError => _hasUnexpectedError;

  Future<void> restoreSession() async {
    _currentUser = await _userRepository.currentUser();
    final needed = _currentUser == null
        ? null
        : await _codeNeeded(failOffline: false);
    _isInitialising = false;
    if (needed != null) {
      await _startCode(needed);
    } else {
      notifyListeners();
    }
  }

  // =========================
  // LOGIN
  // =========================

  /// Signs in; an unverified email or a phone not used before then asks
  /// for an emailed code (see [pendingCode]).
  Future<bool> login({required String email, required String password}) async {
    CodePurpose? needed;
    final ok = await _run(() async {
      final account = await _userRepository.signIn(
        email: email,
        password: password,
      );
      try {
        needed = await _codeNeeded(failOffline: true);
      } on Exception {
        // Not let in without the check: sign out again.
        await _userRepository.signOut();
        rethrow;
      }
      _pendingCode = needed;
      return account;
    });
    if (ok && needed != null) await _startCode(needed!);
    return ok;
  }

  // =========================
  // REGISTER
  // =========================

  Future<bool> register({
    required String name,
    required int age,
    required UserRole role,
    required String email,
    required String password,
    String phoneNumber = '',
  }) async {
    final ok = await _run(() async {
      final account = await _userRepository.register(
        name: name,
        age: age,
        role: role,
        email: email,
        password: password,
        phoneNumber: phoneNumber,
      );
      // Set before the account shows, so the home screen never flashes.
      _pendingCode = _userRepository.isEmailVerified
          ? null
          : CodePurpose.register;
      return account;
    });
    final needed = _pendingCode;
    if (ok && needed != null) await _startCode(needed);
    return ok;
  }

  // =========================
  // LOGOUT
  // =========================

  /// Updates the signed-in user's name and age (FR5.3).
  Future<bool> updateDetails({
    required String name,
    required int age,
    String? phoneNumber,
  }) => _run(
    () => _userRepository.updateDetails(
      name: name,
      age: age,
      phoneNumber: phoneNumber,
    ),
  );

  /// Forgot password: emails a code to [email]. For privacy the answer is
  /// the same whether or not [email] has an account.
  Future<bool> sendResetCode(String email) => _runWithoutAccount(
    () => _sendCode(CodePurpose.reset, email: email),
  );

  /// Forgot password: sets [newPassword] when [code] is right.
  Future<bool> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => _runWithoutAccount(
    () => _userRepository.confirmCode(
      CodePurpose.reset,
      code,
      email: email,
      newPassword: newPassword,
    ),
  );

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _runWithoutAccount(
    () => _userRepository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    ),
  );

  Future<bool> _runWithoutAccount(Future<void> Function() action) =>
      _run(() async {
        await action();
        return _currentUser;
      }, keepUser: true);

  Future<void> logout() async {
    await _userRepository.signOut();
    _currentUser = null;
    _pendingCode = null;
    _codeSentAt = null;
    notifyListeners();
  }

  void clearError() {
    if (_error == null && !_hasUnexpectedError) return;
    _error = null;
    _hasUnexpectedError = false;
    notifyListeners();
  }

  /// Runs [action]; with [keepUser] the signed-in user is left unchanged
  /// (the action's account result is ignored).
  Future<bool> _run(
    Future<UserAccount?> Function() action, {
    bool keepUser = false,
  }) async {
    _isLoading = true;
    _error = null;
    _hasUnexpectedError = false;
    notifyListeners();
    try {
      final account = await action();
      if (!keepUser) {
        _currentUser = account;
      }
      return true;
    } on AuthException catch (e) {
      _error = e.error;
      return false;
    } on Exception {
      _hasUnexpectedError = true;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
