import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/User Repository/user.dart';
import '../../../Data_layer/repository/User Repository/user_account.dart';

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
  bool get isInitialising => _isInitialising;
  bool get isLoading => _isLoading;
  AuthError? get error => _error;
  bool get hasUnexpectedError => _hasUnexpectedError;

  Future<void> restoreSession() async {
    _currentUser = await _userRepository.currentUser();
    _isInitialising = false;
    notifyListeners();
  }

  // =========================
  // LOGIN
  // =========================

  Future<bool> login({required String email, required String password}) =>
      _run(() => _userRepository.signIn(email: email, password: password));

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
  }) => _run(
    () => _userRepository.register(
      name: name,
      age: age,
      role: role,
      email: email,
      password: password,
      phoneNumber: phoneNumber,
    ),
  );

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
      if (!keepUser) _currentUser = account;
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
