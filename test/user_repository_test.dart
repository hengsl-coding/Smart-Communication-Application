import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/service/Local Auth Service/local_auth.dart';

import 'test_helpers.dart';

void main() {
  late UserRepository repository;

  setUp(() async {
    repository = UserRepository(LocalAuthService(await createTestDatabase()));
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
      throwsA(
        isA<AuthException>().having(
          (e) => e.error,
          'error',
          AuthError.emailInUse,
        ),
      ),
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
    final account = await repository.signIn(
      email: ' ALICE@example.com ',
      password: 'secret1',
    );
    expect(account.name, 'Alice');
  });
}
