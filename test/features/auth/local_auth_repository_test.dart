import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_communication_app/core/storage/local_store.dart';
import 'package:smart_communication_app/features/auth/data/auth_repository.dart';
import 'package:smart_communication_app/features/auth/data/local_auth_repository.dart';
import 'package:smart_communication_app/features/auth/data/user_account.dart';

void main() {
  late LocalAuthRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repository =
        LocalAuthRepository(LocalStore(await SharedPreferences.getInstance()));
  });

  Future<UserAccount> registerAlice() => repository.register(
        name: 'Alice',
        age: 72,
        role: UserRole.elderly,
        email: 'Alice@Example.com',
        password: 'secret1',
      );

  test('register signs the user in and persists the session', () async {
    final account = await registerAlice();
    expect(account.email, 'alice@example.com');
    expect((await repository.currentUser())?.userId, account.userId);
  });

  test('rejects a duplicate email regardless of case', () async {
    await registerAlice();
    expect(
      registerAlice(),
      throwsA(isA<AuthException>()
          .having((e) => e.error, 'error', AuthError.emailInUse)),
    );
  });

  test('signIn checks the password and signOut clears the session', () async {
    await registerAlice();
    await repository.signOut();
    expect(await repository.currentUser(), isNull);

    expect(
      repository.signIn(email: 'alice@example.com', password: 'wrong!'),
      throwsA(isA<AuthException>()),
    );
    final account =
        await repository.signIn(email: ' ALICE@example.com ', password: 'secret1');
    expect(account.name, 'Alice');
  });
}
