import 'dart:async';

import 'package:smart_communication_app/UI_layer/view/Home View/widgets/alert_location_map.dart';

/// Runs before every test file: widget tests have no network, so the
/// alert map draws its circle and pins without OpenStreetMap tiles.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AlertLocationMap.showTiles = false;
  await testMain();
}
