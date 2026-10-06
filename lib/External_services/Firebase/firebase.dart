import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

/// Gateway to the Firebase SDKs: Authentication, Cloud Firestore and Cloud
/// Messaging.
///
/// [initialise] returns `null` when no Firebase project is configured (the
/// placeholder `firebase_options.dart`) or Firebase cannot start; the app
/// then keeps working in on-device mode.
class FirebaseExternal {
  FirebaseExternal({
    required this.auth,
    required this.firestore,
    this.messaging,
  });

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;

  /// `null` in tests and where push messaging is unavailable.
  final FirebaseMessaging? messaging;

  /// Development only: `--dart-define=USE_FIREBASE_EMULATOR=true` uses the
  /// Auth and Firestore emulators on the development PC (10.0.2.2 from the
  /// Android emulator) instead of the live project.
  static const bool useEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATOR',
  );
  static const String _emulatorHost = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: '10.0.2.2',
  );

  static Future<FirebaseExternal?> initialise() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      if (useEmulators && kDebugMode) {
        await FirebaseAuth.instance.useAuthEmulator(_emulatorHost, 9099);
        FirebaseFirestore.instance.useFirestoreEmulator(_emulatorHost, 8080);
        debugPrint('Using the local Firebase emulators at $_emulatorHost');
      }
    } catch (e) {
      debugPrint('Firebase not available, using on-device mode: $e');
      return null;
    }
    return FirebaseExternal(
      auth: FirebaseAuth.instance,
      firestore: FirebaseFirestore.instance,
      messaging: FirebaseMessaging.instance,
    );
  }

  /// Current FCM registration token, or `null` when unavailable or
  /// notification permission is denied.
  Future<String?> pushToken() async {
    final messaging = this.messaging;
    if (messaging == null) return null;
    try {
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return null;
      }
      return await messaging.getToken();
    } catch (e) {
      debugPrint('FCM token unavailable: $e');
      return null;
    }
  }

  Stream<String> get pushTokenRefreshes =>
      messaging?.onTokenRefresh ?? const Stream.empty();
}
