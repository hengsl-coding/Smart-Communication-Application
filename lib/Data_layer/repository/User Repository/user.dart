import '../../service/Auth Service/auth_service.dart';

export '../../service/Auth Service/auth_service.dart' show CodePurpose;
import '../Contact Repository/phone_number.dart';
import 'user_account.dart';

enum AuthError {
  emailInUse,
  invalidCredentials,
  weakPassword,
  network,
  notAvailable,
  wrongCode,
  tooSoon,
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

  /// Emails a 6-digit code (see [AuthService.sendCode]).
  Future<void> sendCode(CodePurpose purpose, {String email = ''}) =>
      _guard(() => authService.sendCode(purpose, email: email));

  /// Checks an emailed code (see [AuthService.confirmCode]).
  Future<void> confirmCode(
    CodePurpose purpose,
    String code, {
    String email = '',
    String newPassword = '',
  }) => _guard(
    () => authService.confirmCode(
      purpose,
      code,
      email: email,
      newPassword: newPassword,
    ),
  );

  /// Whether this phone has passed a sign-in code for the account.
  Future<bool> isDeviceTrusted() => _guard(authService.isDeviceTrusted);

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
        AuthFailure.invalidCredentials => AuthError.invalidCredentials,
        AuthFailure.weakPassword => AuthError.weakPassword,
        AuthFailure.network => AuthError.network,
        AuthFailure.notAvailable => AuthError.notAvailable,
        AuthFailure.wrongCode => AuthError.wrongCode,
        AuthFailure.tooSoon => AuthError.tooSoon,
      });
    }
  }
}
