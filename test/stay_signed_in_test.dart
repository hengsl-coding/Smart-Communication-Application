import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user.dart';
import 'package:smart_communication_app/Data_layer/repository/User Repository/user_account.dart';
import 'package:smart_communication_app/Data_layer/service/Cloud Database Service/cloud_database.dart';
import 'package:smart_communication_app/Data_layer/service/Firebase Auth Service/firebase_auth_service.dart';
import 'package:smart_communication_app/External_services/Firebase/firebase.dart';

import 'test_helpers.dart';

/// Firebase on Android when the app has just opened: the account signed
/// in on this phone is still being restored, so `currentUser` is empty
/// at first and the account arrives a moment later.
class _RestoringAuth extends MockFirebaseAuth {
  _RestoringAuth({super.signedIn, super.mockUser});

  bool restored = false;

  @override
  User? get currentUser => restored ? super.currentUser : null;

  User? get _savedUser => super.currentUser;

  @override
  Stream<User?> authStateChanges() => Stream.fromFuture(
    Future<User?>.delayed(const Duration(milliseconds: 200), () {
      restored = true;
      return _savedUser;
    }),
  );
}

void main() {
  Future<UserRepository> repositoryWith(MockFirebaseAuth auth) async {
    final firebase = FirebaseExternal(
      auth: auth,
      firestore: FakeFirebaseFirestore(),
    );
    return UserRepository(
      FirebaseAuthService(
        firebase,
        CloudDatabaseService(firebase),
        await createTestDatabase(),
      ),
    );
  }

  test(
    'a returning user stays signed in while Firebase restores them',
    () async {
      final auth = _RestoringAuth(
        signedIn: true,
        mockUser: MockUser(
          uid: 'elder-1',
          email: 'ahkow@example.com',
          displayName: 'Ah Kow',
        ),
      );
      final repository = await repositoryWith(auth);

      // Asked straight away, before Firebase has restored the account: it
      // waits for it instead of reporting "nobody signed in".
      final user = await repository.currentUser();
      expect(user, isNotNull);
      expect(user!.userId, 'elder-1');
      expect(user.email, 'ahkow@example.com');
    },
  );

  test(
    'nobody signed in on this phone: the login, without a long wait',
    () async {
      final repository = await repositoryWith(MockFirebaseAuth());
      final started = DateTime.now();
      expect(await repository.currentUser(), isNull);
      expect(
        DateTime.now().difference(started),
        lessThan(FirebaseAuthService.restoreWait),
      );
    },
  );

  test('signed in with a password once: still signed in next time', () async {
    final auth = MockFirebaseAuth();
    final first = await repositoryWith(auth);
    await first.register(
      name: 'Ah Kow',
      age: 75,
      role: UserRole.elderly,
      email: 'ahkow@example.com',
      password: 'secret1',
    );
    // The app opens again on the same phone (same Firebase sign-in).
    final again = await repositoryWith(auth);
    expect((await again.currentUser())?.email, 'ahkow@example.com');
  });
}
