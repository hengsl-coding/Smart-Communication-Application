import 'dart:async';

import 'package:smart_communication_app/UI_layer/view/Home View/widgets/alert_location_map.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Morning Briefing ViewModel/morning_briefing_viewmodel.dart';

/// Runs before every test file: widget tests have no network, so the
/// alert map draws its circle and pins without OpenStreetMap tiles; the
/// morning briefing sees the afternoon unless a test gives its own clock.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AlertLocationMap.showTiles = false;
  MorningBriefingViewModel.defaultClock = () {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 15);
  };
  await testMain();
}
