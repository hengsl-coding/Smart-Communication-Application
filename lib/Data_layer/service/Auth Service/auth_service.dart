/// Why sign-up or sign-in failed.
enum AuthFailure {
  emailInUse,

  /// Another account already uses the phone number (one number, one
  /// account).
  phoneInUse,
  invalidCredentials,
  weakPassword,
  network,

  /// The feature needs Firebase (e.g. password reset e-mails).
  notAvailable,
}

class AuthServiceException implements Exception {
  const AuthServiceException(this.failure);

  final AuthFailure failure;

  @override
  String toString() => 'AuthServiceException($failure)';
}

/// Account sign-up, sign-in and session. Implemented on the device
/// (`LocalAuthService`) and with Firebase Authentication
/// (`FirebaseAuthService`).
///
/// Accounts are maps with `userId`, `email`, `name`, `age`, `role`,
/// `createdAt` and `isActive`.
abstract interface class AuthService {
  /// The signed-in account, or `null`.
  Future<Map<String, dynamic>?> currentAccount();

  /// Creates the account from [profile], signs it in and returns it.
  /// Throws [AuthServiceException].
  Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> profile,
  });

  /// Throws [AuthServiceException] when the credentials do not match.
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  });

  Future<void> signOut();

  /// Updates the signed-in account's [changes] (e.g. name, age) and returns
  /// the updated account.
  Future<Map<String, dynamic>> updateAccount(Map<String, dynamic> changes);

  /// Sends a password reset link to [email].
  Future<void> sendPasswordReset(String email);

  /// Whether the signed-in account's email address is verified. Always
  /// true on the device, where no email is involved.
  bool get isEmailVerified;

  /// Emails the signed-in user a link that verifies their address.
  Future<void> sendEmailVerification();

  /// Re-reads the account from the server; returns [isEmailVerified].
  Future<bool> refreshEmailVerified();

  /// Checks the signed-in user's [password]; with Firebase this also renews
  /// the sign-in, which deleting the account needs. Throws
  /// [AuthServiceException] ([AuthFailure.invalidCredentials]).
  Future<void> verifyPassword(String password);

  /// Deletes the signed-in account itself and signs out (call
  /// [verifyPassword] first).
  Future<void> deleteAccount();

  /// Changes the signed-in user's password after checking the current one.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
