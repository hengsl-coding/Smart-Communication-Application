import '../../service/Local Database Service/local_database.dart';
import 'user_profile.dart';

/// Profile and personalisation (Heng Siang Lun's User Profile Management,
/// FR5.1 – FR5.5). Stored on the device in `user_profiles` and synced to
/// Cloud Firestore `user_profiles/{uid}` when Firebase is configured.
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

  /// The profile now and after every change (e.g. edited on another screen
  /// or restored from the cloud).
  Stream<UserProfile> watchProfile(String userId) async* {
    yield getProfile(userId);
    yield* localDatabaseService
        .collectionChanges(_collection)
        .map((_) => getProfile(userId));
  }

  Future<void> saveProfile(UserProfile profile) =>
      localDatabaseService.setCollection(_collection, [
        for (final map in localDatabaseService.getCollection(_collection))
          if (map['userId'] != profile.userId) map,
        profile.toMap(),
      ]);
}
