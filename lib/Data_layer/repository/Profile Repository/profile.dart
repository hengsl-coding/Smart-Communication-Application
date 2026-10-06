import '../../service/Local Database Service/local_database.dart';
import 'user_profile.dart';

/// Reads and updates the signed-in user's voice preferences.
class ProfileRepository {
  final LocalDatabaseService localDatabaseService;

  ProfileRepository(this.localDatabaseService);

  static const String _collection = 'user_profiles';

  /// Returns the stored profile, or defaults when none has been saved yet.
  UserProfile getProfile(String userId) {
    for (final map in localDatabaseService.getCollection(_collection)) {
      if (map['userId'] == userId) return UserProfile.fromMap(map);
    }
    return UserProfile(userId: userId);
  }

  Future<void> saveProfile(UserProfile profile) =>
      localDatabaseService.setCollection(_collection, [
        for (final map in localDatabaseService.getCollection(_collection))
          if (map['userId'] != profile.userId) map,
        profile.toMap(),
      ]);
}
