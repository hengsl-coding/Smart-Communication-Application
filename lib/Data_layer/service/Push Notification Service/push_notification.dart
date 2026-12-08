import '../../../External_services/Firebase/firebase.dart';

/// This phone's push (FCM) token, so caregiver alerts can reach it.
class PushNotificationService {
  PushNotificationService(this._firebase);

  final FirebaseExternal _firebase;

  Future<String?> pushToken() => _firebase.pushToken();

  /// New tokens when FCM rotates them.
  Stream<String> get pushTokenRefreshes => _firebase.pushTokenRefreshes;
}
