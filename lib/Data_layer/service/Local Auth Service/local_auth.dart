import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

import '../Auth Service/auth_service.dart';
import '../Local Database Service/local_database.dart';

/// Device-only sign-in, used when no Firebase project is configured.
/// Passwords are stored as salted SHA-256 hashes, never in plain text.
class LocalAuthService implements AuthService {
  final LocalDatabaseService localDatabaseService;
  final Uuid _uuid;

  LocalAuthService(this.localDatabaseService, {this._uuid = const Uuid()});

  static const String _accountsCollection = 'local_accounts';
  static const String _sessionKey = 'session_user_id';

  String? get currentUserId => localDatabaseService.getValue(_sessionKey);

  @override
  Future<Map<String, dynamic>?> currentAccount() async {
    final userId = currentUserId;
    return userId == null ? null : getAccount(userId);
  }

  Map<String, dynamic>? getAccount(String userId) {
    for (final record in _records()) {
      final account = record['account'] as Map<String, dynamic>;
      if (account['userId'] == userId) return account;
    }
    return null;
  }

  bool emailExists(String email) {
    final normalised = _normaliseEmail(email);
    return _records().any((r) => r['account']['email'] == normalised);
  }

  /// Whether an account other than [userId] uses [phone] (one number, one
  /// account).
  bool _phoneUsed(String phone, String? userId) =>
      phone.isNotEmpty &&
      _records().any((r) {
        final account = r['account'] as Map<String, dynamic>;
        return account['phoneNumber'] == phone && account['userId'] != userId;
      });

  /// Creates the account, signs it in and returns the stored account map
  /// ([profile] plus the generated `userId` and normalised `email`).
  @override
  Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
    required Map<String, dynamic> profile,
  }) async {
    if (emailExists(email)) {
      throw const AuthServiceException(AuthFailure.emailInUse);
    }
    if (_phoneUsed(profile['phoneNumber'] as String? ?? '', null)) {
      throw const AuthServiceException(AuthFailure.phoneInUse);
    }
    final account = {
      ...profile,
      'userId': _uuid.v4(),
      'email': _normaliseEmail(email),
    };
    final salt = _uuid.v4();
    await localDatabaseService.setCollection(_accountsCollection, [
      ..._records(),
      {'account': account, 'salt': salt, 'passwordHash': _hash(password, salt)},
    ]);
    await localDatabaseService.setValue(
      _sessionKey,
      account['userId'] as String,
    );
    return account;
  }

  @override
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    final normalised = _normaliseEmail(email);
    for (final record in _records()) {
      final account = record['account'] as Map<String, dynamic>;
      if (account['email'] == normalised &&
          record['passwordHash'] == _hash(password, record['salt'] as String)) {
        await localDatabaseService.setValue(
          _sessionKey,
          account['userId'] as String,
        );
        return account;
      }
    }
    throw const AuthServiceException(AuthFailure.invalidCredentials);
  }

  @override
  Future<Map<String, dynamic>> updateAccount(
    Map<String, dynamic> changes,
  ) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const AuthServiceException(AuthFailure.invalidCredentials);
    }
    if (_phoneUsed(changes['phoneNumber'] as String? ?? '', userId)) {
      throw const AuthServiceException(AuthFailure.phoneInUse);
    }
    Map<String, dynamic>? updated;
    final records = [
      for (final record in _records())
        if ((record['account'] as Map<String, dynamic>)['userId'] == userId)
          {
            ...record,
            'account': updated = {
              ...record['account'] as Map<String, dynamic>,
              ...changes,
            },
          }
        else
          record,
    ];
    await localDatabaseService.setCollection(_accountsCollection, records);
    return updated!;
  }

  /// On-device accounts involve no email, so there is nothing to verify.
  @override
  bool get isEmailVerified => true;

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<bool> refreshEmailVerified() async => true;

  /// On-device accounts have no e-mail service to send a reset link.
  @override
  Future<void> sendPasswordReset(String email) async =>
      throw const AuthServiceException(AuthFailure.notAvailable);

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final userId = currentUserId;
    final records = _records();
    final index = records.indexWhere(
      (r) => (r['account'] as Map<String, dynamic>)['userId'] == userId,
    );
    if (index < 0 ||
        records[index]['passwordHash'] !=
            _hash(currentPassword, records[index]['salt'] as String)) {
      throw const AuthServiceException(AuthFailure.invalidCredentials);
    }
    final salt = _uuid.v4();
    records[index] = {
      ...records[index],
      'salt': salt,
      'passwordHash': _hash(newPassword, salt),
    };
    await localDatabaseService.setCollection(_accountsCollection, records);
  }

  @override
  Future<void> signOut() => localDatabaseService.removeValue(_sessionKey);

  @override
  Future<void> verifyPassword(String password) async {
    final userId = currentUserId;
    final record = _records()
        .where(
          (r) => (r['account'] as Map<String, dynamic>)['userId'] == userId,
        )
        .firstOrNull;
    if (record == null ||
        record['passwordHash'] != _hash(password, record['salt'] as String)) {
      throw const AuthServiceException(AuthFailure.invalidCredentials);
    }
  }

  @override
  Future<void> deleteAccount() async {
    final userId = currentUserId;
    await localDatabaseService.setCollection(_accountsCollection, [
      for (final r in _records())
        if ((r['account'] as Map<String, dynamic>)['userId'] != userId) r,
    ]);
    await signOut();
  }

  List<Map<String, dynamic>> _records() =>
      localDatabaseService.getCollection(_accountsCollection);

  String _normaliseEmail(String email) => email.trim().toLowerCase();

  String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();
}
