import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

import '../../../core/storage/local_store.dart';
import 'auth_repository.dart';
import 'user_account.dart';

/// Device-only accounts for the offline prototype. Passwords are stored as
/// salted SHA-256 hashes, never in plain text.
class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository(this._store, {this._uuid = const Uuid()});

  static const String _accountsKey = 'local_accounts';
  static const String _sessionKey = 'session_user_id';

  final LocalStore _store;
  final Uuid _uuid;

  @override
  Future<UserAccount?> currentUser() async {
    final userId = _store.readString(_sessionKey);
    if (userId == null) return null;
    for (final record in _store.readList(_accountsKey)) {
      if (record['account']['userId'] == userId) {
        return UserAccount.fromMap(record['account'] as Map<String, dynamic>);
      }
    }
    return null;
  }

  @override
  Future<UserAccount> register({
    required String name,
    required int age,
    required UserRole role,
    required String email,
    required String password,
  }) async {
    final normalisedEmail = email.trim().toLowerCase();
    final records = _store.readList(_accountsKey);
    if (records.any((r) => r['account']['email'] == normalisedEmail)) {
      throw const AuthException(AuthError.emailInUse);
    }

    final account = UserAccount(
      userId: _uuid.v4(),
      name: name.trim(),
      age: age,
      role: role,
      email: normalisedEmail,
      createdAt: DateTime.now(),
    );
    final salt = _uuid.v4();
    records.add({
      'account': account.toMap(),
      'salt': salt,
      'passwordHash': _hash(password, salt),
    });
    await _store.writeList(_accountsKey, records);
    await _store.writeString(_sessionKey, account.userId);
    return account;
  }

  @override
  Future<UserAccount> signIn({
    required String email,
    required String password,
  }) async {
    final normalisedEmail = email.trim().toLowerCase();
    for (final record in _store.readList(_accountsKey)) {
      final account = record['account'] as Map<String, dynamic>;
      if (account['email'] == normalisedEmail &&
          record['passwordHash'] == _hash(password, record['salt'] as String)) {
        await _store.writeString(_sessionKey, account['userId'] as String);
        return UserAccount.fromMap(account);
      }
    }
    throw const AuthException(AuthError.invalidCredentials);
  }

  @override
  Future<void> signOut() => _store.remove(_sessionKey);

  String _hash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();
}
