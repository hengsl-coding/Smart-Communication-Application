import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../External_services/Firebase/firebase.dart';
import '../Auth Service/auth_service.dart';
import '../Cloud Database Service/cloud_database.dart';
import '../Local Database Service/local_database.dart';

/// Sign-up and sign-in with Firebase Authentication (email and password).
///
/// The account details live in `users/{uid}` (Chapter 4, Table 4.2.5.1) and
/// a copy is cached on the device so a signed-in user can open the app
/// offline. `user_directory/{email}` lets an elderly user find a registered
/// caregiver by email when sending a link invitation, without exposing the
/// full user list; `phone_directory/{number}` lets a contact's number be
/// checked against PulseChat accounts in the same way.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService(
    this.firebaseExternal,
    this.cloudDatabaseService,
    this.localDatabaseService,
  );

  final FirebaseExternal firebaseExternal;
  final CloudDatabaseService cloudDatabaseService;
  final LocalDatabaseService localDatabaseService;

  static const Duration _serverTimeLimit = Duration(seconds: 8);

  FirebaseAuth get _auth => firebaseExternal.auth;

  static String directoryPath(String email) =>
      'user_directory/${normaliseEmail(email)}';

  static String normaliseEmail(String email) => email.trim().toLowerCase();

  static String phonePath(String e164) => 'phone_directory/$e164';

  /// How long the app waits, when it opens, for Firebase to bring back
  /// the account signed in on this phone before showing the login.
  static const Duration restoreWait = Duration(seconds: 3);

  /// On Android, Firebase restores the signed-in account from the phone a
  /// moment after the app starts, so `currentUser` can still be empty
  /// when it is first asked. Waiting for Firebase's first answer keeps a
  /// returning user signed in instead of asking for the password again.
  Future<User?> _restoredUser() async {
    try {
      return await _auth.authStateChanges().first.timeout(
        restoreWait,
        onTimeout: () => _auth.currentUser,
      );
    } catch (e) {
      debugPrint('Signed-in account not restored: $e');
      return _auth.currentUser;
    }
  }

  @override
  Future<Map<String, dynamic>?> currentAccount() async {
    final user = _auth.currentUser ?? await _restoredUser();
    if (user == null) return null;
    final cached = _cachedAccount(user.uid);
    if (cached != null) {
      // Refresh in the background; the cached copy opens the app offline.
      unawaited(
        _fetchAccount(user.uid)
            .then((account) async {
              // Accounts made before the directories appear in them, and
              // linked people can see this account still exists.
              if (account != null) await _publishDirectoryEntry(account);
              return account;
            })
            .catchError((_) => null),
      );
      return cached;
    }
    try {
      return await _fetchAccount(user.uid) ?? _fallbackAccount(user);
    } catch (e) {
      debugPrint('Account details unavailable: $e');
      return _fallbackAccount(user);
    }
  }

  @override
  Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> profile,
  }) => _guard(() async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: normaliseEmail(email),
      password: password,
    );
    final uid = credential.user!.uid;
    // One number, one account: a number another account uses is refused,
    // and the account just made is removed again.
    final phone = profile['phoneNumber'] as String? ?? '';
    if (await _phoneTakenByOther(phone, uid)) {
      await credential.user!.delete();
      throw const AuthServiceException(AuthFailure.phoneInUse);
    }
    final account = {...profile, 'userId': uid, 'email': normaliseEmail(email)};
    await _cacheAccount(account);
    await cloudDatabaseService.setDocument('users/$uid', account);
    await _publishDirectoryEntry(account);
    return account;
  });

  @override
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) => _guard(() async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: normaliseEmail(email),
      password: password,
    );
    final user = credential.user!;
    final account =
        await _fetchAccount(user.uid).catchError((_) => null) ??
        _cachedAccount(user.uid) ??
        _fallbackAccount(user);
    unawaited(_publishDirectoryEntry(account).catchError((_) {}));
    return account;
  });

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  bool get isEmailVerified => _auth.currentUser?.emailVerified ?? false;

  /// Firebase emails a link to its own page that verifies the address.
  @override
  Future<void> sendEmailVerification() =>
      _guard(() async => _auth.currentUser?.sendEmailVerification());

  /// Re-reads the account and renews its sign-in token, so a link tapped
  /// in Gmail (even on another device) is seen straight away.
  @override
  Future<bool> refreshEmailVerified() => _guard(() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    if (isEmailVerified) {
      // Security rules read the verified flag from the token.
      await _auth.currentUser?.getIdToken(true);
    }
    return isEmailVerified;
  });

  /// Firebase e-mails a link to its own page for choosing a new password.
  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: normaliseEmail(email)));

  @override
  Future<void> verifyPassword(String password) => _guard(() async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: password),
    );
  });

  @override
  Future<void> deleteAccount() => _guard(() async {
    final uid = _auth.currentUser?.uid;
    await _auth.currentUser?.delete();
    if (uid != null) {
      await localDatabaseService.removeValue('cloud_account_$uid');
    }
  });

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _guard(() async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    // Firebase requires a recent sign-in before a password change.
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: email, password: currentPassword),
    );
    await user.updatePassword(newPassword);
  });

  @override
  Future<Map<String, dynamic>> updateAccount(
    Map<String, dynamic> changes,
  ) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthServiceException(AuthFailure.invalidCredentials);
    }
    final before = await currentAccount();
    // A new number another account uses is refused.
    final newPhone = changes['phoneNumber'] as String? ?? '';
    if (newPhone != (before?['phoneNumber'] ?? '') &&
        await _phoneTakenByOther(newPhone, user.uid)) {
      throw const AuthServiceException(AuthFailure.phoneInUse);
    }
    final account = {...?before, ...changes};
    await _cacheAccount(account);
    await cloudDatabaseService.setDocument(
      'users/${user.uid}',
      changes,
      merge: true,
    );
    unawaited(_publishDirectoryEntry(account).catchError((_) {}));
    // A changed number: the old one no longer leads to this account.
    final oldPhone = before?['phoneNumber'] as String? ?? '';
    if (oldPhone.isNotEmpty && oldPhone != account['phoneNumber']) {
      unawaited(
        cloudDatabaseService
            .deleteDocument(phonePath(oldPhone))
            .catchError((_) {}),
      );
    }
    return account;
  }

  Future<Map<String, dynamic>?> _fetchAccount(String uid) async {
    final account = await cloudDatabaseService
        .getDocument('users/$uid')
        .timeout(_serverTimeLimit);
    if (account != null) await _cacheAccount(account);
    return account;
  }

  /// Account created outside the app (e.g. in the Firebase console).
  Map<String, dynamic> _fallbackAccount(User user) => {
    'userId': user.uid,
    'email': user.email ?? '',
    'name': user.displayName ?? user.email ?? '',
    'age': 0,
    'role': 'elderly',
    'createdAt': DateTime.now().toIso8601String(),
    'isActive': true,
  };

  Future<void> _publishDirectoryEntry(Map<String, dynamic> account) async {
    await cloudDatabaseService.setDocument(
      directoryPath(account['email'] as String),
      {
        'userId': account['userId'],
        'name': account['name'],
        'role': account['role'],
      },
    );
    await _publishPhoneEntry(account);
  }

  /// Whether another account than [uid] is listed with [phone].
  Future<bool> _phoneTakenByOther(String phone, String uid) async {
    if (phone.isEmpty) return false;
    final Map<String, dynamic>? entry;
    try {
      entry = await cloudDatabaseService.getDocument(phonePath(phone));
    } catch (e) {
      // Offline: Firebase cannot be asked, so the account cannot be made.
      throw const AuthServiceException(AuthFailure.network);
    }
    return entry != null && entry['userId'] != uid;
  }

  /// Lets others find this account by the phone number in its details.
  /// Another account may already use the number (rules refuse it then).
  Future<void> _publishPhoneEntry(Map<String, dynamic> account) async {
    final phone = account['phoneNumber'] as String? ?? '';
    if (phone.isEmpty) return;
    try {
      await cloudDatabaseService.setDocument(phonePath(phone), {
        'userId': account['userId'],
        'name': account['name'],
        'role': account['role'],
      });
    } catch (e) {
      debugPrint('Phone number not listed in the directory: $e');
    }
  }

  Map<String, dynamic>? _cachedAccount(String uid) {
    final raw = localDatabaseService.getValue('cloud_account_$uid');
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> _cacheAccount(Map<String, dynamic> account) =>
      localDatabaseService.setValue(
        'cloud_account_${account['userId']}',
        jsonEncode(account),
      );

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthServiceException(switch (e.code) {
        'email-already-in-use' => AuthFailure.emailInUse,
        'weak-password' => AuthFailure.weakPassword,
        'network-request-failed' || 'too-many-requests' => AuthFailure.network,
        _ => AuthFailure.invalidCredentials,
      });
    }
  }
}
