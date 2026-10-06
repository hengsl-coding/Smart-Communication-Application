import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../data/user_account.dart';

/// Session state for the whole app: who is signed in and their role, which
/// drives role-based navigation in `AppGate`.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository);

  final AuthRepository _repository;

  UserAccount? _user;
  bool _isInitialising = true;
  bool _isBusy = false;
  AuthError? _error;
  bool _hasUnexpectedError = false;

  UserAccount? get user => _user;
  bool get isInitialising => _isInitialising;
  bool get isBusy => _isBusy;
  AuthError? get error => _error;
  bool get hasUnexpectedError => _hasUnexpectedError;

  Future<void> restoreSession() async {
    _user = await _repository.currentUser();
    _isInitialising = false;
    notifyListeners();
  }

  Future<bool> signIn({required String email, required String password}) =>
      _run(() => _repository.signIn(email: email, password: password));

  Future<bool> register({
    required String name,
    required int age,
    required UserRole role,
    required String email,
    required String password,
  }) =>
      _run(() => _repository.register(
            name: name,
            age: age,
            role: role,
            email: email,
            password: password,
          ));

  Future<void> signOut() async {
    await _repository.signOut();
    _user = null;
    notifyListeners();
  }

  void clearError() {
    if (_error == null && !_hasUnexpectedError) return;
    _error = null;
    _hasUnexpectedError = false;
    notifyListeners();
  }

  Future<bool> _run(Future<UserAccount> Function() action) async {
    _isBusy = true;
    _error = null;
    _hasUnexpectedError = false;
    notifyListeners();
    try {
      _user = await action();
      return true;
    } on AuthException catch (e) {
      _error = e.error;
      return false;
    } on Exception {
      _hasUnexpectedError = true;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
