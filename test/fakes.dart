import 'package:flutter/widgets.dart' show Navigator;
import 'package:flutter_test/flutter_test.dart';

import 'dart:typed_data';
import 'dart:async';

import 'package:smart_communication_app/External_services/Battery/battery.dart';

import 'package:smart_communication_app/External_services/Call Screening/call_screening.dart';

import 'package:smart_communication_app/External_services/Live Updates/live_updates.dart';

import 'package:smart_communication_app/External_services/Foreground Service/fs.dart';
import 'package:smart_communication_app/External_services/Map Launcher/ml.dart';
import 'package:smart_communication_app/External_services/Audio Player/ap.dart';
import 'package:smart_communication_app/External_services/Audio Recorder/ar.dart';
import 'package:smart_communication_app/External_services/Local Notifications/ln.dart';
import 'package:smart_communication_app/External_services/Location Services/gl.dart';
import 'package:smart_communication_app/External_services/Motion Sensors/ms.dart';
import 'package:smart_communication_app/External_services/Phone Dialler/pd.dart';
import 'package:smart_communication_app/External_services/Speech Recognition/stt.dart';
import 'package:smart_communication_app/External_services/Image Picker/ip.dart';
import 'package:smart_communication_app/External_services/File Picker/fp.dart';
import 'package:smart_communication_app/External_services/Contact Picker/cp.dart';
import 'package:smart_communication_app/External_services/Text To Speech/tts.dart';
import 'package:smart_communication_app/External_services/Permissions/permissions.dart';
import 'package:smart_communication_app/External_services/Ringtone/rt.dart';
import 'package:smart_communication_app/External_services/WebRTC/webrtc.dart';
import 'package:smart_communication_app/app_dependencies.dart'
    show AppDependencies;

typedef ScheduledNotification = ({
  DateTime at,
  NotificationRepeat repeat,
  String title,
  String body,
  String payload,
  List<String> actionLabels,
  bool alarm,
});

/// Records notifications instead of calling the Android plugin.
class FakeLocalNotificationsExternal extends LocalNotificationsExternal {
  /// Lock-screen information shown, by id (removed when cancelled).
  final Map<int, ({String title, String body})> lockScreen = {};

  @override
  Future<void> showLockScreenInfo({
    required int id,
    required String title,
    required String body,
  }) async => lockScreen[id] = (title: title, body: body);

  final Map<int, ScheduledNotification> scheduled = {};
  final List<int> cancelled = [];
  final List<({int id, String title, String body})> safetyAlerts = [];
  final List<({int id, String title, String body, String? payload})> messages =
      [];

  @override
  Future<void> showMessage({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async =>
      messages.add((id: id, title: title, body: body, payload: payload));
  int alarmsShown = 0;
  bool isAlarmShowing = false;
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

  /// Times the full-screen permission was asked for.
  int fullScreenRequests = 0;

  @override
  Future<bool> requestFullScreenPermission() async {
    fullScreenRequests++;
    return true;
  }

  @override
  Future<void> schedule({
    required int id,
    required DateTime at,
    required NotificationRepeat repeat,
    required String title,
    required String body,
    required String payload,
    required List<({String id, String label})> actions,
    bool alarm = false,
  }) async {
    if (failSchedule) throw Exception('scheduling failed');
    scheduled[id] = (
      alarm: alarm,
      at: at,
      repeat: repeat,
      title: title,
      body: body,
      payload: payload,
      actionLabels: [for (final a in actions) a.label],
    );
  }

  /// The next safety alerts throw (e.g. notifications blocked).
  int failSafetyAlerts = 0;

  @override
  Future<void> showSafetyAlert({
    required int id,
    required String title,
    required String body,
  }) async {
    if (failSafetyAlerts > 0) {
      failSafetyAlerts--;
      throw Exception('notification not shown');
    }
    safetyAlerts.add((id: id, title: title, body: body));
  }

  @override
  Future<void> showAlarm({
    required int id,
    required String title,
    required String body,
  }) async {
    alarmsShown++;
    isAlarmShowing = true;
  }

  @override
  Future<void> cancel(int id) async {
    scheduled.remove(id);
    cancelled.add(id);
    lockScreen.remove(id);
    if (id == 0) isAlarmShowing = false;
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

  /// Fails the next phrase, including the service's one retry.
  set failNext(bool value) => _failsLeft = value ? 2 : 0;
  bool get failNext => _failsLeft > 0;
  int _failsLeft = 0;

  /// Fails only the first attempt, so the retry succeeds.
  void failOnce() => _failsLeft = 1;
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
    if (_failsLeft > 0) {
      _failsLeft--;
      return Future.value(SpeakResult.failed);
    }
    if (autoComplete) return Future.value(SpeakResult.completed);
    final completer = Completer<SpeakResult>();
    _current = completer;
    return completer.future;
  }

  /// Simulates an engine that never confirms it stopped or finished.
  bool silentEngine = false;

  @override
  Future<void> stop() async {
    if (silentEngine) return Completer<void>().future;
    _complete(SpeakResult.cancelled);
  }

  void _complete(SpeakResult result) {
    final completer = _current;
    _current = null;
    if (completer != null && !completer.isCompleted) completer.complete(result);
  }
}

/// Simulated GPS: tests choose the permission result and push readings.
class FakeLocationExternal extends LocationExternal {
  LocationAccess access = LocationAccess.granted;
  LocationReading? current;
  int permissionRequests = 0;
  StreamController<LocationReading>? _readings;

  bool get isMonitoring => _readings != null && !_readings!.isClosed;

  /// Sends a reading to the active monitoring stream.
  void emit(LocationReading reading) => _readings!.add(reading);

  /// The location stream fails (e.g. location briefly unavailable).
  void failStream() => _readings!.addError(Exception('location lost'));

  @override
  Future<LocationAccess> ensurePermission({bool request = true}) async {
    if (request) permissionRequests++;
    return access;
  }

  @override
  Future<LocationReading> currentReading() async =>
      current ?? (throw Exception('no fix'));

  @override
  Stream<LocationReading> readings({required Duration interval}) {
    _readings = StreamController<LocationReading>(
      onCancel: () => _readings?.close(),
    );
    return _readings!.stream;
  }

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

/// Simulated motion sensors: tests push accelerometer and gyroscope readings.
class FakeMotionSensorsExternal extends MotionSensorsExternal {
  final StreamController<MotionSample> accelerometerReadings =
      StreamController<MotionSample>.broadcast();
  final StreamController<MotionSample> gyroscopeReadings =
      StreamController<MotionSample>.broadcast();

  bool get isListening => accelerometerReadings.hasListener;

  @override
  Stream<MotionSample> accelerometer() => accelerometerReadings.stream;

  @override
  Stream<MotionSample> gyroscope() => gyroscopeReadings.stream;

  /// Pushes a fall at [start]: rotation while falling, a 3.5 g impact, then
  /// the phone lying still for three seconds.
  void simulateFall(DateTime start) {
    DateTime at(int ms) => start.add(Duration(milliseconds: ms));
    accelerometerReadings.add(MotionSample(0, 9.8, 0, at(0)));
    gyroscopeReadings.add(MotionSample(4, 2, 0, at(300)));
    accelerometerReadings.add(MotionSample(20, 25, 5, at(400)));
    for (var ms = 600; ms <= 3600; ms += 200) {
      accelerometerReadings.add(MotionSample(0, 0, 9.8, at(ms)));
    }
  }
}

/// Records dialled numbers instead of opening the phone dialler.
class FakePhoneDiallerExternal extends PhoneDiallerExternal {
  final List<String> dialled = [];

  /// The phone app does not open (e.g. none installed).
  bool fail = false;

  @override
  Future<bool> launchDialler(String phoneNumber) async {
    if (fail) return false;
    dialled.add(phoneNumber);
    return true;
  }
}

/// Stands in for PulseChat voice calls, which always connect here: the
/// numbers called, in order. (People are never called on the phone
/// dialler.)
class FakeInAppCalls {
  FakeInAppCalls(AppDependencies app) {
    app.contactListViewModel.appCall = (contact) async {
      called.add(contact.phoneNumber);
      return true;
    };
  }

  final List<String> called = [];
}

/// Records the foreground service instead of starting it.
class FakeForegroundServiceExternal extends ForegroundServiceExternal {
  bool running = false;
  bool usesLocation = false;
  String? text;
  int starts = 0;

  @override
  Future<bool> get isRunning async => running;

  @override
  Future<bool> start({
    required String title,
    required String text,
    required bool useLocation,
  }) async {
    starts++;
    running = true;
    usesLocation = useLocation;
    this.text = text;
    return true;
  }

  @override
  Future<void> stop() async => running = false;
}

/// Simulated photo picker: [nextPath] is "chosen" (`null` = cancelled).
class FakeImagePickerExternal implements ImagePickerExternal {
  String? nextPath = 'screenshot.png';

  @override
  Future<String?> pickImagePath() async => nextPath;

  /// The next photo chosen for a chat (`null` = cancelled).
  Uint8List? nextChatPhoto = Uint8List.fromList(List.filled(2000, 7));

  @override
  Future<Uint8List?> pickChatPhoto({required bool fromCamera}) async {
    lastFromCamera = fromCamera;
    return nextChatPhoto;
  }

  /// Meal photos come from the same "camera" as chat photos.
  @override
  Future<Uint8List?> pickFoodPhoto({required bool fromCamera}) =>
      pickChatPhoto(fromCamera: fromCamera);

  /// The next "chosen" profile photo (`null` = cancelled).
  Uint8List? nextPhoto = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
  bool? lastFromCamera;

  @override
  Future<Uint8List?> pickProfilePhoto({required bool fromCamera}) async {
    lastFromCamera = fromCamera;
    return nextPhoto;
  }
}

/// Simulated speech recognition: tests decide what was "said".
class FakeSpeechRecognitionExternal extends SpeechRecognitionExternal {
  bool available = true;
  bool permission = true;
  String? lastLocale;
  final _controller = StreamController<SpeechEvent>.broadcast();

  @override
  Stream<SpeechEvent> get events => _controller.stream;

  @override
  Future<bool> get hasPermission async => permission;

  @override
  Future<bool> initialise() async => available && permission;

  @override
  Future<void> listen({
    required String localeId,
    Duration listenFor = const Duration(seconds: 15),
    Duration pauseFor = const Duration(seconds: 3),
  }) async => lastLocale = localeId;

  @override
  Future<void> stop() async => _controller.add(const SpeechEvent.stopped());

  @override
  Future<void> cancel() async {}

  /// The user says [text]: partial words, then the final result.
  void say(String text) {
    final words = text.split(' ');
    _controller.add(SpeechEvent.words(words.first, isFinal: false));
    _controller.add(SpeechEvent.words(text, isFinal: true));
    _controller.add(const SpeechEvent.stopped());
  }

  void fail(SpeechFailure failure) =>
      _controller.add(SpeechEvent.failed(failure));
}

/// A reading [metresNorth] of Kuala Lumpur city centre.
LocationReading readingNear({
  double metresNorth = 0,
  double accuracy = 10,
  DateTime? at,
}) => LocationReading(
  latitude: 3.1390 + metresNorth / 111320,
  longitude: 101.6869,
  accuracyMetres: accuracy,
  timestamp: at ?? DateTime(2030, 1, 1, 9),
);

/// Lets queued microtasks and stream events run.
Future<void> settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Simulated file chooser and viewer.
class FakeFilesExternal implements FilesExternal {
  PickedFile? nextFile = PickedFile(
    name: 'clinic-letter.pdf',
    bytes: Uint8List.fromList(List.filled(3000, 1)),
  );
  final List<String> opened = [];

  @override
  Future<PickedFile?> pickFile() async => nextFile;

  @override
  Future<bool> open(String name, Uint8List bytes) async {
    opened.add(name);
    return true;
  }
}

/// Simulated phone contact picker: [next] is "picked" (`null` = cancelled).
class FakeContactPickerExternal implements ContactPickerExternal {
  PickedContact? next = const PickedContact(
    name: 'Tan Siew Lan',
    phoneNumber: '+60 12-987 6543',
  );
  bool fail = false;

  @override
  Future<PickedContact?> pickContact() async {
    if (fail) throw Exception('picker unavailable');
    return next;
  }
}

/// Simulated maps app / browser: records each link it is asked to open.
class FakeMapLauncherExternal implements MapLauncherExternal {
  const FakeMapLauncherExternal([this.opened]);

  final List<Uri>? opened;

  @override
  Future<bool> openUrl(Uri uri) async {
    opened?.add(uri);
    return true;
  }
}

/// Simulated microphone for voice messages.
class FakeAudioRecorderExternal implements AudioRecorderExternal {
  bool permission = true;
  bool isRecording = false;
  int cancelled = 0;

  /// What [stop] returns.
  Uint8List recording = Uint8List.fromList(List.filled(4000, 3));

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<void> start() async {
    isRecording = true;
  }

  @override
  Future<Uint8List?> stop() async {
    isRecording = false;
    return recording;
  }

  @override
  Future<void> cancel() async {
    isRecording = false;
    cancelled++;
  }

  /// How loud the microphone is while recording.
  double soundLevel = 0.5;

  @override
  Future<double?> level() async => isRecording ? soundLevel : null;
}

/// Simulated audio player: records what it plays; [report] and [finish]
/// act as the playback moving on and reaching the end.
class FakeAudioPlayerExternal implements AudioPlayerExternal {
  final played = <Uint8List>[];
  int paused = 0;
  int resumed = 0;
  int stopped = 0;
  void Function(Duration position)? _onPosition;
  void Function()? _onComplete;

  @override
  Future<void> play(
    Uint8List bytes, {
    required void Function(Duration position) onPosition,
    required void Function() onComplete,
  }) async {
    played.add(bytes);
    _onPosition = onPosition;
    _onComplete = onComplete;
  }

  @override
  Future<void> pause() async {
    paused++;
  }

  @override
  Future<void> resume() async {
    resumed++;
  }

  @override
  Future<void> stop() async {
    stopped++;
  }

  void report(Duration position) => _onPosition?.call(position);

  void finish() => _onComplete?.call();
}

/// Simulated permissions: everything in [granted] is allowed.
class FakePermissionsExternal extends PermissionsExternal {
  Set<AppPermission> granted = AppPermission.values.toSet();
  final requested = <AppPermission>[];

  @override
  Future<bool> isGranted(AppPermission permission) async =>
      granted.contains(permission);

  @override
  Future<bool> request(AppPermission permission) async {
    requested.add(permission);
    return granted.contains(permission);
  }

  @override
  Future<bool> openSettings() async => true;
}

/// Simulated ringtone.
class FakeRingtoneExternal implements RingtoneExternal {
  bool isRinging = false;
  int rang = 0;

  @override
  Future<void> ring() async {
    isRinging = true;
    rang++;
  }

  @override
  Future<void> stop() async {
    isRinging = false;
  }
}

/// Simulated camera, microphone and WebRTC connection: [connect], [drop]
/// and [fail] act as the network does.
class FakeCallMediaExternal implements CallMediaExternal {
  bool isOpen = false;
  bool? openedWithVideo;
  bool microphoneOn = true;
  bool cameraOn = true;
  bool speakerOn = false;
  int cameraSwitches = 0;
  int closed = 0;
  Map<String, dynamic>? remoteDescription;
  final receivedCandidates = <Map<String, dynamic>>[];
  void Function(Map<String, dynamic> candidate)? _onCandidate;
  void Function(CallLinkState state)? _onState;

  @override
  bool get isSupported => true;

  @override
  RTCVideoRenderer? get localView => null;

  @override
  RTCVideoRenderer? get remoteView => null;

  @override
  Future<void> open({
    required bool video,
    required void Function(Map<String, dynamic> candidate) onCandidate,
    required void Function(CallLinkState state) onState,
  }) async {
    isOpen = true;
    openedWithVideo = video;
    _onCandidate = onCandidate;
    _onState = onState;
    // A route is found straight away, as on a real phone.
    onCandidate({
      'candidate': 'route-$video',
      'sdpMid': '0',
      'sdpMLineIndex': 0,
    });
  }

  @override
  Future<Map<String, dynamic>> createOffer() async => {
    'sdp': 'offer-sdp',
    'type': 'offer',
  };

  /// Answering fails while setting up (e.g. the microphone is busy).
  bool failAnswer = false;

  /// When set, making the answer waits for it (a slow phone).
  Completer<void>? holdAnswer;

  @override
  Future<Map<String, dynamic>> answer(Map<String, dynamic> offer) async {
    if (failAnswer) throw Exception('could not set up the call');
    final hold = holdAnswer;
    if (hold != null) await hold.future;
    remoteDescription = offer;
    return {'sdp': 'answer-sdp', 'type': 'answer'};
  }

  @override
  Future<void> setAnswer(Map<String, dynamic> answer) async {
    remoteDescription = answer;
  }

  @override
  Future<void> addCandidate(Map<String, dynamic> candidate) async {
    receivedCandidates.add(candidate);
  }

  @override
  void setMicrophoneOn(bool on) {
    microphoneOn = on;
  }

  @override
  void setCameraOn(bool on) {
    cameraOn = on;
  }

  /// Each time the camera was turned on (true) or off (false) mid-call.
  final videoChanges = <bool>[];

  @override
  Future<void> setVideo(bool on) async {
    videoChanges.add(on);
    cameraOn = on;
  }

  @override
  Future<void> switchCamera() async {
    cameraSwitches++;
  }

  @override
  Future<void> setSpeakerOn(bool on) async {
    speakerOn = on;
  }

  @override
  Future<void> close() async {
    isOpen = false;
    closed++;
  }

  void connect() => _onState?.call(CallLinkState.connected);
  void drop() => _onState?.call(CallLinkState.interrupted);
  void fail() => _onState?.call(CallLinkState.failed);
  void findRoute(Map<String, dynamic> candidate) =>
      _onCandidate?.call(candidate);
}

/// Records the countdown notification instead of calling Android.
class FakeLiveUpdatesExternal implements LiveUpdatesExternal {
  /// (title, text, startAt, dueAt) of each countdown shown.
  final List<(String, String, DateTime, DateTime)> shown = [];
  int cancels = 0;

  @override
  Future<void> schedule({
    required String title,
    required String text,
    required DateTime startAt,
    required DateTime dueAt,
  }) async => shown.add((title, text, startAt, dueAt));

  @override
  Future<void> cancel() async => cancels++;
}

/// Android call screening as the tests decide: whether the user allows it,
/// what was configured, and the calls warned about.
class FakeCallScreeningExternal implements CallScreeningExternal {
  bool supported = true;
  bool hasRole = false;
  bool enabled = false;

  /// What the user answers to Android's prompt.
  bool allow = true;
  int roleRequests = 0;
  ({
    bool enabled,
    List<String> trusted,
    List<String> blocked,
    Map<String, String> texts,
  })?
  configured;
  List<WarnedCall> calls = [];

  @override
  Future<CallScreeningStatus> status() async =>
      (supported: supported, hasRole: hasRole, enabled: enabled);

  @override
  Future<bool> requestRole() async {
    roleRequests++;
    hasRole = allow;
    return allow;
  }

  @override
  Future<void> configure({
    required bool enabled,
    required List<String> trusted,
    required List<String> blocked,
    required Map<String, String> texts,
  }) async {
    this.enabled = enabled;
    configured = (
      enabled: enabled,
      trusted: trusted,
      blocked: blocked,
      texts: texts,
    );
  }

  @override
  Future<List<WarnedCall>> recent() async => calls;

  @override
  Future<void> clearRecent() async => calls = [];
}

/// A battery the tests set.
class FakeBatteryExternal implements BatteryExternal {
  int? percent = 80;
  bool charging = false;

  @override
  Future<int?> level() async => percent;

  @override
  Future<bool> isCharging() async => charging;
}

/// [finder] on the app's pages only, not in the "Speaking..." panel (which
/// sits below the Navigator and repeats what was said).
Finder onPage(Finder finder) =>
    find.descendant(of: find.byType(Navigator).first, matching: finder);
