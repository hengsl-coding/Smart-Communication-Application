import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/User Repository/account_deletion.dart';
import '../../../Data_layer/repository/User Repository/user.dart';
import '../../../Data_layer/repository/User Repository/user_account.dart';

/// Session state for the whole app: who is signed in and their role, which
/// drives role-based navigation in `AppGate`.
class AuthenticationViewModel extends ChangeNotifier {
  final UserRepository _userRepository;

  AuthenticationViewModel(
    this._userRepository, {
    this.accountDeletion,
    this.onRegistered,
  });

  /// A new account was registered (e.g. its privacy consent is recorded:
  /// registering needs the tick box).
  final Future<void> Function(String userId)? onRegistered;

  /// "Delete my account and data".
  final AccountDeletionRepository? accountDeletion;

  /// Deletes the signed-in account and all its data after checking
  /// [password]; `false` with [error] set when it could not.
  Future<bool> deleteAccount(String password) async {
    final user = _currentUser;
    final deletion = accountDeletion;
    if (user == null || deletion == null) return false;
    _isLoading = true;
    _error = null;
    _hasUnexpectedError = false;
    notifyListeners();
    try {
      await deletion.deleteEverything(
        userId: user.userId,
        email: user.email,
        password: password,
      );
      _currentUser = null;
      _emailVerified = true;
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

  UserAccount? _currentUser;
  bool _isInitialising = true;
  bool _isLoading = false;
  AuthError? _error;
  bool _hasUnexpectedError = false;

  UserAccount? get currentUser => _currentUser;

  /// [currentUser] once the email is verified: only then does the app sync
  /// the account's data to this phone.
  UserAccount? get activeUser => needsEmailVerification ? null : _currentUser;

  /// Signed in, but the email address is not verified yet: the app asks
  /// the user to tap the link Firebase emailed them.
  bool get needsEmailVerification => _currentUser != null && !_emailVerified;
  bool _emailVerified = true;

  /// A new verification email can be asked for this long after the last.
  static const Duration resendWait = Duration(seconds: 60);
  DateTime? _verificationSentAt;

  /// Seconds before "Resend" works again (0 when it does).
  int get resendSecondsLeft {
    final sent = _verificationSentAt;
    if (sent == null) return 0;
    final left = resendWait - DateTime.now().difference(sent);
    return left.isNegative ? 0 : left.inSeconds + 1;
  }

  /// Checks again whether the link was tapped (e.g. back from Gmail):
  /// `true` or `false`, or `null` when it could not be checked (offline).
  Future<bool?> checkEmailVerified() async {
    if (_currentUser == null) return false;
    try {
      _emailVerified = await _userRepository.refreshEmailVerified();
    } on Exception {
      return null;
    } finally {
      notifyListeners();
    }
    return _emailVerified;
  }

  /// Sends the verification email again; `false` while [resendWait] has not
  /// passed or it could not be sent.
  Future<bool> resendVerificationEmail() async {
    if (_currentUser == null || resendSecondsLeft > 0) return false;
    try {
      await _userRepository.sendEmailVerification();
      _verificationSentAt = DateTime.now();
      notifyListeners();
      return true;
    } on Exception {
      return false;
    }
  }

  bool get isInitialising => _isInitialising;
  bool get isLoading => _isLoading;
  AuthError? get error => _error;
  bool get hasUnexpectedError => _hasUnexpectedError;

  Future<void> restoreSession() async {
    _currentUser = await _userRepository.currentUser();
    _emailVerified = _currentUser == null || _userRepository.isEmailVerified;
    _isInitialising = false;
    notifyListeners();
  }

  // =========================
  // LOGIN
  // =========================

  Future<bool> login({required String email, required String password}) =>
      _run(() => _userRepository.signIn(email: email, password: password));

  /// After registering, the verification email goes out straight away.
  Future<void> _sendFirstVerification() async {
    if (_emailVerified) return;
    try {
      await _userRepository.sendEmailVerification();
      _verificationSentAt = DateTime.now();
    } on Exception {
      // "Resend" on the verify screen tries again.
    }
    notifyListeners();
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
    final ok = await _run(
      () => _userRepository.register(
        name: name,
        age: age,
        role: role,
        email: email,
        password: password,
        phoneNumber: phoneNumber,
      ),
    );
    final newUser = _currentUser;
    if (ok && newUser != null) await onRegistered?.call(newUser.userId);
    if (ok) await _sendFirstVerification();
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

  /// Sends a password reset link (Forgot Password).
  Future<bool> sendPasswordReset(String email) =>
      _runWithoutAccount(() => _userRepository.sendPasswordReset(email));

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
        return _currentUser!;
      }, keepUser: true);

  Future<void> logout() async {
    await _userRepository.signOut();
    _currentUser = null;
    _emailVerified = true;
    _verificationSentAt = null;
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
        _emailVerified = _userRepository.isEmailVerified;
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
