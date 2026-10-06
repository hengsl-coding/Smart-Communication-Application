import '../../service/Local Auth Service/local_auth.dart';
import 'user_account.dart';

enum AuthError { emailInUse, invalidCredentials }

class AuthException implements Exception {
  const AuthException(this.error);

  final AuthError error;

  @override
  String toString() => 'AuthException($error)';
}

/// Account and session data for both roles. Built on [LocalAuthService] for
/// the offline prototype; switching to Firebase Authentication only changes
/// the service this repository depends on.
class UserRepository {
  final LocalAuthService localAuthService;

  UserRepository(this.localAuthService);

  Future<UserAccount?> currentUser() async {
    final userId = localAuthService.currentUserId;
    if (userId == null) return null;
    final account = localAuthService.getAccount(userId);
    return account == null ? null : UserAccount.fromMap(account);
  }

  Future<UserAccount> register({
    required String name,
    required int age,
    required UserRole role,
    required String email,
    required String password,
  }) async {
    if (localAuthService.emailExists(email)) {
      throw const AuthException(AuthError.emailInUse);
    }
    final account = await localAuthService.signUp(
      email: email,
      password: password,
      profile: {
        'name': name.trim(),
        'age': age,
        'role': role.name,
        'createdAt': DateTime.now().toIso8601String(),
        'isActive': true,
      },
    );
    return UserAccount.fromMap(account);
  }

  Future<UserAccount> signIn({
    required String email,
    required String password,
  }) async {
    final account = await localAuthService.signIn(
      email: email,
      password: password,
    );
    if (account == null) {
      throw const AuthException(AuthError.invalidCredentials);
    }
    return UserAccount.fromMap(account);
  }

  Future<void> signOut() => localAuthService.signOut();
}
