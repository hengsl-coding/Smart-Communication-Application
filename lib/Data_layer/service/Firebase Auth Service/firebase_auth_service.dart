import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../External_services/Firebase/firebase.dart';
import '../Auth Service/auth_service.dart';
import '../Cloud Database Service/cloud_database.dart';
import '../Local Database Service/installation_id.dart';
import '../Local Database Service/local_database.dart';

/// Sign-up and sign-in with Firebase Authentication (email and password).
///
/// The account details live in `users/{uid}` (Chapter 4, Table 4.2.5.1) and
/// a copy is cached on the device so a signed-in user can open the app
/// offline. `user_directory/{email}` lets an elderly user find a registered
/// caregiver by email when sending a link invitation, without exposing the
/// full user list.
///
/// Emailed one-time codes (sign-up, Forgot password, a new phone) are made
/// and checked by the Cloud Functions `requestOtp` and `verifyOtp`
/// (functions/otp.js); the phones that passed one are in
/// `trusted_devices/{uid}`.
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

  @override
  Future<Map<String, dynamic>?> currentAccount() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final cached = _cachedAccount(user.uid);
    if (cached != null) {
      // Refresh in the background; the cached copy opens the app offline.
      unawaited(_fetchAccount(user.uid).catchError((_) => null));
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

  @override
  Future<void> sendCode(CodePurpose purpose, {String email = ''}) =>
      _callOtp('requestOtp', {
        'purpose': purpose.name,
        'email': normaliseEmail(email),
      });

  @override
  Future<void> confirmCode(
    CodePurpose purpose,
    String code, {
    String email = '',
    String newPassword = '',
  }) async {
    await _callOtp('verifyOtp', {
      'purpose': purpose.name,
      'email': normaliseEmail(email),
      'code': code.trim(),
      if (purpose == CodePurpose.reset) 'newPassword': newPassword,
      if (purpose != CodePurpose.reset)
        'deviceId': await installationId(localDatabaseService),
    });
    if (purpose == CodePurpose.register) {
      // The server marked the email verified; read it back.
      await _auth.currentUser?.reload().catchError((_) {});
    }
    if (purpose != CodePurpose.reset) await _rememberTrusted();
  }

  String get _trustedKey => 'trusted_device_${_auth.currentUser?.uid}';

  Future<void> _rememberTrusted() =>
      localDatabaseService.setValue(_trustedKey, 'true');

  /// Without Cloud Functions no code can be sent, so every phone is
  /// trusted (tests and older setups).
  @override
  Future<bool> isDeviceTrusted() => _guard(() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null || firebaseExternal.callFunction == null) return true;
    // Known on this phone already: no wait for the server, even offline.
    if (localDatabaseService.getValue(_trustedKey) == 'true') return true;
    final trusted = await cloudDatabaseService
        .getDocument('trusted_devices/$uid')
        .timeout(_serverTimeLimit);
    final ids = (trusted?['deviceIds'] as List?) ?? const [];
    final isTrusted = ids.contains(await installationId(localDatabaseService));
    if (isTrusted) await _rememberTrusted();
    return isTrusted;
  });

  Future<void> _callOtp(String name, Map<String, Object?> data) async {
    final call = firebaseExternal.callFunction;
    if (call == null) {
      throw const AuthServiceException(AuthFailure.notAvailable);
    }
    try {
      await call(name, data).timeout(const Duration(seconds: 30));
    } on CloudFunctionException catch (e) {
      throw AuthServiceException(switch (e.code) {
        'permission-denied' || 'not-found' => AuthFailure.wrongCode,
        'resource-exhausted' => AuthFailure.tooSoon,
        'invalid-argument' => AuthFailure.weakPassword,
        'failed-precondition' || 'unimplemented' => AuthFailure.notAvailable,
        _ => AuthFailure.network,
      });
    } on TimeoutException {
      throw const AuthServiceException(AuthFailure.network);
    }
  }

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
    final account = {...?await currentAccount(), ...changes};
    await _cacheAccount(account);
    await cloudDatabaseService.setDocument(
      'users/${user.uid}',
      changes,
      merge: true,
    );
    unawaited(_publishDirectoryEntry(account).catchError((_) {}));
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

  Future<void> _publishDirectoryEntry(Map<String, dynamic> account) =>
      cloudDatabaseService.setDocument(
        directoryPath(account['email'] as String),
        {
          'userId': account['userId'],
          'name': account['name'],
          'role': account['role'],
        },
      );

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
