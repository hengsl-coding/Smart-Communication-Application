import '../../../External_services/Battery/battery.dart';

/// The phone's battery charge and whether it is charging.
class BatteryService {
  BatteryService(this._external);

  final BatteryExternal _external;

  Future<int?> level() => _external.level();

  Future<bool> isCharging() => _external.isCharging();
}
