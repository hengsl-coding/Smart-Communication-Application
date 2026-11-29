import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/service/Screen Time Service/screen_time.dart';
import 'package:smart_communication_app/External_services/Usage Stats/us.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/Screen Time ViewModel/screen_time_viewmodel.dart';

/// Simulated usage statistics.
class FakeUsageStatsExternal implements UsageStatsExternal {
  bool access = true;
  int requested = 0;
  List<ScreenEvent> events = [];

  @override
  Future<bool> hasAccess() async => access;

  @override
  Future<void> requestAccess() async {
    requested++;
  }

  @override
  Future<List<ScreenEvent>> screenEvents(DateTime start, DateTime end) async =>
      [
        for (final e in events)
          if (!e.at.isBefore(start) && !e.at.isAfter(end)) e,
      ];
}

void main() {
  final day = DateTime(2026, 11, 18);
  DateTime at(int hour, [int minute = 0, int dayOffset = 0]) =>
      DateTime(day.year, day.month, day.day + dayOffset, hour, minute);
  ScreenEvent on(DateTime t) => (at: t, on: true);
  ScreenEvent off(DateTime t) => (at: t, on: false);

  group('screen-on time', () {
    test('adds up each on-off stretch inside the window', () {
      final events = [
        on(at(6)),
        off(at(7)),
        on(at(9)),
        off(at(9, 30)),
        on(at(23)),
      ];
      expect(
        ScreenTimeService.screenOnWithin(events, at(0), at(0, 0, 1)),
        const Duration(hours: 2, minutes: 30),
      );
      // Waking hours only: 6:30 – 7:00 and 9:00 – 9:30.
      expect(
        ScreenTimeService.screenOnWithin(events, at(6, 30), at(22)),
        const Duration(hours: 1),
      );
    });

    test('a screen already on, or still on, counts to the window edge', () {
      expect(
        ScreenTimeService.screenOnWithin([off(at(8))], at(6), at(10)),
        const Duration(hours: 2),
      );
      expect(
        ScreenTimeService.screenOnWithin([on(at(9))], at(6), at(10)),
        const Duration(hours: 1),
      );
      expect(
        ScreenTimeService.screenOnWithin([off(at(5)), on(at(9))], at(6), at(8)),
        Duration.zero,
      );
    });
  });

  group('screen time view model', () {
    test('today: on the screen, away from it, and a note', () async {
      final usage = FakeUsageStatsExternal()
        ..events = [
          // Late last night: 23:00 – 23:45.
          on(at(23, 0, -1)),
          off(at(23, 45, -1)),
          // Today 8:00 – 9:00 and 12:00 – 12:30.
          on(at(8)),
          off(at(9)),
          on(at(12)),
          off(at(12, 30)),
        ];
      final screen = ScreenTimeViewModel(
        ScreenTimeService(usage, clock: () => at(14)),
      );
      await screen.refresh();
      expect(screen.hasAccess, isTrue);
      expect(screen.week, hasLength(7));
      final today = screen.today!;
      expect(today.onScreen, const Duration(hours: 1, minutes: 30));
      // 7:00 – 14:00 awake so far, 1 h 30 min of it on the screen.
      expect(today.offScreen, const Duration(hours: 5, minutes: 30));
      expect(today.lateNight, const Duration(minutes: 45));
      expect(screen.advice, ScreenTimeAdvice.lateNight);
    });

    test('usage access turned off: caregivers get an empty week, not the '
        'old figures', () async {
      final usage = FakeUsageStatsExternal();
      final shared = <List<Object>>[];
      final screen = ScreenTimeViewModel(
        ScreenTimeService(usage, clock: () => at(14)),
        share: shared.add,
      );
      await screen.refresh();
      expect(shared.last, hasLength(7));
      usage.access = false;
      await screen.refresh();
      expect(screen.week, isEmpty);
      expect(shared.last, isEmpty);
    });

    test('without usage access it asks for it', () async {
      final usage = FakeUsageStatsExternal()..access = false;
      final screen = ScreenTimeViewModel(ScreenTimeService(usage));
      await screen.refresh();
      expect(screen.hasAccess, isFalse);
      expect(screen.week, isEmpty);
      await screen.requestAccess();
      expect(usage.requested, 1);
    });
  });
}
