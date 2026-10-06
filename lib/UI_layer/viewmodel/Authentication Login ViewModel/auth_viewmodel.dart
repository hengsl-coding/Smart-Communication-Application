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
  }) => _run(
    () => _userRepository.register(
      name: name,
      age: age,
      role: role,
      email: email,
      password: password,
    ),
  );

  // =========================
  // LOGOUT
  // =========================

  /// Updates the signed-in user's name and age (FR5.3).
  Future<bool> updateDetails({required String name, required int age}) =>
      _run(() => _userRepository.updateDetails(name: name, age: age));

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

  Future<bool> _run(Future<UserAccount> Function() action) async {
    _isLoading = true;
    _error = null;
    _hasUnexpectedError = false;
    notifyListeners();
    try {
      _currentUser = await action();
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
