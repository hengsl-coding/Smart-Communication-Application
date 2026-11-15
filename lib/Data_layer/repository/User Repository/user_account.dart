/// The user's explicitly selected role. Age is never used to decide the role.
enum UserRole { elderly, caregiver }

/// Shared `UserAccount` entity (Chapter 4, Table 4.2.2.1).
class UserAccount {
  const UserAccount({
    required this.userId,
    required this.name,
    required this.age,
    required this.role,
    required this.email,
    required this.createdAt,
    this.phoneNumber = '',
    this.isActive = true,
  });

  final String userId;
  final String name;
  final int age;
  final UserRole role;
  final String email;

  /// Normalised E.164 number given when registering (empty for older
  /// accounts). An elderly user's is shared with caregivers they approve,
  /// so they can call them.
  final String phoneNumber;
  final DateTime createdAt;
  final bool isActive;

  bool get isElderly => role == UserRole.elderly;

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'name': name,
    'age': age,
    'role': role.name,
    'email': email,
    'phoneNumber': phoneNumber,
    'createdAt': createdAt.toIso8601String(),
    'isActive': isActive,
  };

  factory UserAccount.fromMap(Map<String, dynamic> map) => UserAccount(
    userId: map['userId'] as String,
    name: map['name'] as String,
    age: map['age'] as int,
    role: UserRole.values.byName(map['role'] as String),
    email: map['email'] as String,
    phoneNumber: map['phoneNumber'] as String? ?? '',
    createdAt: DateTime.parse(map['createdAt'] as String),
    isActive: map['isActive'] as bool? ?? true,
  );
}
