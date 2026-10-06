import 'user_account.dart';

enum AuthError { emailInUse, invalidCredentials }

class AuthException implements Exception {
  const AuthException(this.error);

  final AuthError error;

  @override
  String toString() => 'AuthException($error)';
}

/// Authentication contract. [LocalAuthRepository] is used until the Firebase
/// project is created; a Firebase Authentication implementation will replace it.
abstract interface class AuthRepository {
  Future<UserAccount?> currentUser();

  Future<UserAccount> register({
    required String name,
    required int age,
    required UserRole role,
    required String email,
    required String password,
  });

  Future<UserAccount> signIn({required String email, required String password});

  Future<void> signOut();
}
