import '../../service/Auth Service/auth_service.dart';
import '../Contact Repository/phone_number.dart';
import 'user_account.dart';

enum AuthError {
  emailInUse,

  /// Another account already uses the phone number.
  phoneInUse,
  invalidCredentials,
  weakPassword,
  network,
  notAvailable,
}

class AuthException implements Exception {
  const AuthException(this.error);

  final AuthError error;

  @override
  String toString() => 'AuthException($error)';
}

/// Account and session data for both roles, on the device or with Firebase
/// Authentication depending on the [AuthService] it is given.
class UserRepository {
  final AuthService authService;

  UserRepository(this.authService);

  Future<UserAccount?> currentUser() async {
    final account = await authService.currentAccount();
    return account == null ? null : UserAccount.fromMap(account);
  }

  Future<UserAccount> register({
    required String name,
    required int age,
    required UserRole role,
    required String email,
    required String password,
    String phoneNumber = '',
  }) => _guard(() async {
    final account = await authService.signUp(
      email: email,
      password: password,
      profile: {
        'name': name.trim(),
        'age': age,
        'phoneNumber': PhoneNumber.normalise(phoneNumber) ?? '',
        'role': role.name,
        'createdAt': DateTime.now().toIso8601String(),
        'isActive': true,
      },
    );
    return UserAccount.fromMap(account);
  });

  Future<UserAccount> signIn({
    required String email,
    required String password,
  }) => _guard(() async {
    final account = await authService.signIn(email: email, password: password);
    return UserAccount.fromMap(account);
  });

  Future<void> signOut() => authService.signOut();

  Future<void> sendPasswordReset(String email) =>
      _guard(() => authService.sendPasswordReset(email));

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _guard(
    () => authService.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    ),
  );

  /// Whether the signed-in account's email is verified.
  bool get isEmailVerified => authService.isEmailVerified;

  Future<void> sendEmailVerification() =>
      _guard(authService.sendEmailVerification);

  Future<bool> refreshEmailVerified() =>
      _guard(authService.refreshEmailVerified);

  /// Updates the name, age and (when given) phone number of the signed-in
  /// account (FR5.3).
  Future<UserAccount> updateDetails({
    required String name,
    required int age,
    String? phoneNumber,
  }) => _guard(() async {
    final account = await authService.updateAccount({
      'name': name.trim(),
      'age': age,
      if (phoneNumber != null)
        'phoneNumber': PhoneNumber.normalise(phoneNumber) ?? '',
    });
    return UserAccount.fromMap(account);
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthServiceException catch (e) {
      throw AuthException(switch (e.failure) {
        AuthFailure.emailInUse => AuthError.emailInUse,
        AuthFailure.phoneInUse => AuthError.phoneInUse,
        AuthFailure.invalidCredentials => AuthError.invalidCredentials,
        AuthFailure.weakPassword => AuthError.weakPassword,
        AuthFailure.network => AuthError.network,
        AuthFailure.notAvailable => AuthError.notAvailable,
      });
    }
  }
}
