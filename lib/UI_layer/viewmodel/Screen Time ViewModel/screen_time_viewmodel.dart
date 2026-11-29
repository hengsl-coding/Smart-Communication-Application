import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../Data_layer/repository/Wellbeing Repository/wellbeing_summary.dart';
import '../../../Data_layer/service/Screen Time Service/screen_time.dart';

export '../../../Data_layer/service/Screen Time Service/screen_time.dart'
    show ScreenTimeDay;

/// A gentle note under today's screen time.
enum ScreenTimeAdvice {
  /// Plenty of time away from the screen.
  balanced,

  /// Four hours or more on the screen today.
  high,

  /// Half an hour or more late last night.
  lateNight,
}

/// Screen time on the Health tab (both how long the screen was on and the
/// time away from it). Android counts it once the user turns on "Usage
/// access" for the app; it refreshes when the user comes back from that
/// settings page.
class ScreenTimeViewModel extends ChangeNotifier {
  ScreenTimeViewModel(this._service, {this._share});

  final ScreenTimeService _service;

  /// Hands the week to the well-being summary (and the health report).
  final void Function(List<ScreenTimeEntry> week)? _share;

  /// Reloads when the user comes back from the "Usage access" page.
  AppLifecycleListener? _lifecycle;

  static const Duration highUse = Duration(hours: 4);
  static const Duration lateUse = Duration(minutes: 30);

  bool _started = false;
  bool _hasAccess = false;
  bool _isLoading = false;
  bool _failed = false;
  List<ScreenTimeDay> _week = const [];
  bool _disposed = false;

  bool get hasAccess => _hasAccess;
  bool get isLoading => _isLoading;

  /// Usage access is on but the phone gave no answer.
  bool get failed => _failed;

  /// The last seven days, oldest first, today last.
  List<ScreenTimeDay> get week => _week;
  ScreenTimeDay? get today => _week.isEmpty ? null : _week.last;

  ScreenTimeAdvice? get advice {
    final day = today;
    if (day == null) return null;
    if (day.lateNight >= lateUse) return ScreenTimeAdvice.lateNight;
    if (day.onScreen >= highUse) return ScreenTimeAdvice.high;
    return ScreenTimeAdvice.balanced;
  }

  /// Loads once when the Health tab first shows.
  void start() {
    if (_started) return;
    _started = true;
    _lifecycle ??= AppLifecycleListener(onResume: () => unawaited(refresh()));
    unawaited(refresh());
  }

  Future<void> refresh() async {
    if (_isLoading) return;
    _isLoading = true;
    _notify();
    try {
      _hasAccess = await _service.hasAccess();
      _week = _hasAccess ? await _service.lastDays() : const [];
      _failed = false;
      // Also when empty (usage access was turned off): caregivers must
      // not keep seeing the old figures.
      _share?.call([
        for (final d in _week)
          ScreenTimeEntry(
            day: d.day,
            onMinutes: d.onScreen.inMinutes,
            offMinutes: d.offScreen.inMinutes,
            lateNightMinutes: d.lateNight.inMinutes,
          ),
      ]);
    } catch (e) {
      debugPrint('Screen time unavailable: $e');
      _failed = _hasAccess;
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// Opens the phone's "Usage access" page; the numbers load on return.
  Future<void> requestAccess() async {
    _started = true;
    try {
      await _service.requestAccess();
    } catch (e) {
      debugPrint('Usage access page not opened: $e');
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _lifecycle?.dispose();
    super.dispose();
  }
}
