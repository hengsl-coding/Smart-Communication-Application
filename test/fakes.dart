import 'dart:async';

import 'package:smart_communication_app/External_services/Local Notifications/ln.dart';
import 'package:smart_communication_app/External_services/Text To Speech/tts.dart';

typedef ScheduledNotification = ({
  DateTime at,
  NotificationRepeat repeat,
  String title,
  String body,
  String payload,
  List<String> actionLabels,
});

/// Records notifications instead of calling the Android plugin.
class FakeLocalNotificationsExternal extends LocalNotificationsExternal {
  final Map<int, ScheduledNotification> scheduled = {};
  final List<int> cancelled = [];
  bool enabled = true;
  bool failSchedule = false;
  NotificationTap? launchTap;
  void Function(NotificationTap tap)? _onTap;

  /// Simulates the user tapping a notification while the app is open.
  void tap(NotificationTap tap) => _onTap!(tap);

  @override
  Future<NotificationTap?> initialise(
    void Function(NotificationTap tap) onTap,
  ) async {
    _onTap = onTap;
    return launchTap;
  }

  @override
  Future<bool> requestPermission() async => enabled;

  @override
  Future<bool> areNotificationsEnabled() async => enabled;

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required NotificationRepeat repeat,
    required String title,
    required String body,
    required String payload,
    required List<({String id, String label})> actions,
  }) async {
    if (failSchedule) throw Exception('scheduling failed');
    scheduled[id] = (
      at: at,
      repeat: repeat,
      title: title,
      body: body,
      payload: payload,
      actionLabels: [for (final a in actions) a.label],
    );
  }

  @override
  Future<void> cancel(int id) async {
    scheduled.remove(id);
    cancelled.add(id);
  }
}

/// Records speech instead of calling the device TTS engine. Each utterance
/// stays "speaking" until [finishCurrent] unless [autoComplete] is set.
class FakeTextToSpeechExternal extends TextToSpeechExternal {
  FakeTextToSpeechExternal({this.autoComplete = false});

  final bool autoComplete;
  final List<String> spoken = [];
  Set<String> availableLanguages = {'en-US', 'ms-MY'};
  String? language;
  double? speechRate;
  bool failNext = false;
  Completer<SpeakResult>? _current;

  void finishCurrent() => _complete(SpeakResult.completed);

  @override
  Future<bool> setLanguage(String languageTag) async {
    if (!availableLanguages.contains(languageTag)) return false;
    language = languageTag;
    return true;
  }

  @override
  Future<void> setSpeechRate(double rate) async => speechRate = rate;

  @override
  Future<SpeakResult> speak(String text) {
    spoken.add(text);
    if (failNext) {
      failNext = false;
      return Future.value(SpeakResult.failed);
    }
    if (autoComplete) return Future.value(SpeakResult.completed);
    final completer = Completer<SpeakResult>();
    _current = completer;
    return completer.future;
  }

  @override
  Future<void> stop() async => _complete(SpeakResult.cancelled);

  void _complete(SpeakResult result) {
    final completer = _current;
    _current = null;
    if (completer != null && !completer.isCompleted) completer.complete(result);
  }
}

/// Lets queued microtasks and stream events run.
Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
