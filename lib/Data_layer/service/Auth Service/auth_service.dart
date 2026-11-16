/// Why sign-up or sign-in failed.
enum AuthFailure {
  emailInUse,
  invalidCredentials,
  weakPassword,
  network,

  /// The feature needs Firebase (e.g. password reset e-mails).
  notAvailable,

  /// The emailed code is wrong, expired or was tried too often.
  wrongCode,

  /// A new code was asked for too soon after the last one.
  tooSoon,
}

/// What an emailed one-time code is for.
enum CodePurpose {
  /// Proves a new account's email address.
  register,

  /// Lets the user choose a new password (Forgot password).
  reset,

  /// The first sign-in on a phone this account has not used before.
  device,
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

  /// Whether the signed-in account's email address is verified. Always
  /// true on the device, where no email is involved.
  bool get isEmailVerified;

  /// Emails a 6-digit code for [purpose]: to the signed-in user, or to
  /// [email] for [CodePurpose.reset]. Throws [AuthServiceException].
  Future<void> sendCode(CodePurpose purpose, {String email = ''});

  /// Checks [code]. [CodePurpose.register] then marks the email verified
  /// and [CodePurpose.device] trusts this phone (both trust it from then
  /// on); [CodePurpose.reset] sets [newPassword] for [email]. Throws
  /// [AuthServiceException] ([AuthFailure.wrongCode] for a wrong code).
  Future<void> confirmCode(
    CodePurpose purpose,
    String code, {
    String email = '',
    String newPassword = '',
  });

  /// Whether this phone has signed in to the signed-in account with a code
  /// before. Always true on the device.
  Future<bool> isDeviceTrusted();

  /// Changes the signed-in user's password after checking the current one.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
