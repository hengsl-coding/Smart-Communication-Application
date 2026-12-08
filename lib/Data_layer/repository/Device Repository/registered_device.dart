import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../service/Cloud Database Service/cloud_database.dart';
import '../../service/Local Database Service/local_database.dart';
import '../../service/Push Notification Service/push_notification.dart';

/// Registers this phone's FCM token for a signed-in account at
/// `users/{uid}/devices/{deviceId}` (`RegisteredDevice`, FR4.17), and keeps
/// it current when FCM rotates the token. The Cloud Function only sends to
/// active devices with notifications enabled.
class DeviceRepository {
  DeviceRepository(
    this.pushNotificationService,
    this.cloudDatabaseService,
    this.localDatabaseService, {
    this._uuid = const Uuid(),
  });

  final PushNotificationService pushNotificationService;
  final CloudDatabaseService cloudDatabaseService;
  final LocalDatabaseService localDatabaseService;
  final Uuid _uuid;

  static const String _deviceIdKey = 'registered_device_id';

  StreamSubscription<String>? _refreshes;

  /// One id per app installation.
  Future<String> _deviceId() async {
    final existing = localDatabaseService.getValue(_deviceIdKey);
    if (existing != null) return existing;
    final id = _uuid.v4();
    await localDatabaseService.setValue(_deviceIdKey, id);
    return id;
  }

  /// Registers the device for [userId]; returns `false` when no token is
  /// available (e.g. notification permission denied).
  Future<bool> register(String userId) async {
    await _refreshes?.cancel();
    _refreshes = pushNotificationService.pushTokenRefreshes.listen(
      (token) => unawaited(_save(userId, token, notificationsEnabled: true)),
    );
    final token = await pushNotificationService.pushToken();
    await _save(userId, token, notificationsEnabled: token != null);
    return token != null;
  }

  /// Marks the device inactive when its user signs out, so alerts for that
  /// account stop arriving on this phone.
  Future<void> unregister(String userId) async {
    await _refreshes?.cancel();
    _refreshes = null;
    try {
      await cloudDatabaseService.setDocument(
        'users/$userId/devices/${await _deviceId()}',
        {'isActive': false, 'tokenUpdatedAt': DateTime.now().toIso8601String()},
        merge: true,
      );
    } catch (e) {
      debugPrint('Could not unregister device: $e');
    }
  }

  Future<void> _save(
    String userId,
    String? token, {
    required bool notificationsEnabled,
  }) async {
    final deviceId = await _deviceId();
    try {
      await cloudDatabaseService.setDocument(
        'users/$userId/devices/$deviceId',
        {
          'deviceId': deviceId,
          'userId': userId,
          'fcmToken': token,
          'platform': defaultTargetPlatform.name,
          'notificationsEnabled': notificationsEnabled,
          'isActive': true,
          'tokenUpdatedAt': DateTime.now().toIso8601String(),
        },
      );
    } catch (e) {
      debugPrint('Could not register device: $e');
    }
  }
}
