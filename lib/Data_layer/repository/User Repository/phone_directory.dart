import '../../service/Cloud Database Service/cloud_database.dart';
import '../Contact Repository/phone_number.dart';
import 'user_account.dart';

/// A registered PulseChat account found by its phone number.
class DirectoryEntry {
  const DirectoryEntry({
    required this.userId,
    required this.name,
    required this.role,
  });

  factory DirectoryEntry.fromMap(Map<String, dynamic> map) => DirectoryEntry(
    userId: map['userId'] as String? ?? '',
    name: map['name'] as String? ?? '',
    role: map['role'] == UserRole.caregiver.name
        ? UserRole.caregiver
        : UserRole.elderly,
  );

  final String userId;
  final String name;
  final UserRole role;

  bool get isElderly => role == UserRole.elderly;
}

/// Finds whether a phone number belongs to a PulseChat account, as chat
/// apps do when adding a contact: `phone_directory/{E.164 number}` holds
/// the account's id, name and role. One number at a time (security rules
/// allow single look-ups only, never a list), and each account publishes
/// only the number saved in its own account details.
class PhoneDirectoryRepository {
  PhoneDirectoryRepository(this._cloud);

  final CloudDatabaseService _cloud;

  static String pathFor(String e164) => 'phone_directory/$e164';

  /// The account using [phone], or `null` when none does (or the number is
  /// not valid). Throws when the directory cannot be reached.
  Future<DirectoryEntry?> lookup(String phone) async {
    final e164 = PhoneNumber.normalise(phone);
    if (e164 == null) return null;
    final data = await _cloud.getDocument(pathFor(e164));
    if (data == null || (data['userId'] as String? ?? '').isEmpty) return null;
    return DirectoryEntry.fromMap(data);
  }
}
