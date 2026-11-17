import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';

/// Gateway to the phone's battery (battery_plus).
class BatteryExternal {
  BatteryExternal() : _battery = Battery();

  final Battery _battery;

  /// The charge in percent, or `null` when it cannot be read.
  Future<int?> level() async {
    try {
      return await _battery.batteryLevel;
    } catch (e) {
      debugPrint('Battery level unavailable: $e');
      return null;
    }
  }

  /// Whether the phone is charging (or full on the charger).
  Future<bool> isCharging() async {
    try {
      final state = await _battery.batteryState;
      return state == BatteryState.charging || state == BatteryState.full;
    } catch (e) {
      return false;
    }
  }
}
