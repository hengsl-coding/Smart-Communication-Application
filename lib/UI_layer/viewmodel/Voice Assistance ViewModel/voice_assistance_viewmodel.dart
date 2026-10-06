import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Profile Repository/profile.dart';
import '../../../Data_layer/repository/Profile Repository/user_profile.dart';
import '../../../Data_layer/repository/Settings Repository/settings.dart';
import '../../../Data_layer/service/Voice Assistance Service/voice_assistance.dart';

export '../../../Data_layer/service/Voice Assistance Service/voice_assistance.dart'
    show SpeechPriority;

/// App-wide spoken output (UC-05). Any screen can ask it to speak; the
/// service decides the order using the priority rules.
class VoiceAssistanceViewModel extends ChangeNotifier {
  final VoiceAssistanceService _voiceService;
  final ProfileRepository _profileRepository;

  VoiceAssistanceViewModel(this._voiceService, this._profileRepository) {
    _subscription = _voiceService.changes.listen((_) {
      if (!_voiceService.isUnavailable) _unavailableNoticeDismissed = false;
      notifyListeners();
    });
  }

  late final StreamSubscription<void> _subscription;
  StreamSubscription<UserProfile>? _profileSubscription;
  String? _userId;
  UserProfile? _profile;
  bool _unavailableNoticeDismissed = false;

  bool get isSpeaking => _voiceService.isSpeaking;
  String? get currentText => _voiceService.current?.text;
  bool get canReplay => _voiceService.canReplay;
  bool get isUnavailable => _voiceService.isUnavailable;

  /// Show "Voice Assistance is currently unavailable" (UC-05 E1) until the
  /// user dismisses it or speech works again.
  bool get showUnavailableNotice =>
      _voiceService.isUnavailable && !_unavailableNoticeDismissed;

  void dismissUnavailableNotice() {
    _unavailableNoticeDismissed = true;
    notifyListeners();
  }

  SpeechRate get speechRate => _profile?.speechRate ?? SpeechRate.normal;

  bool get automaticReadingEnabled => _profile?.automaticReadingEnabled ?? true;

  /// Loads the signed-in user's voice preferences (`null` when signed out).
  void attachUser(String? userId) {
    if (userId == _userId) return;
    _profileSubscription?.cancel();
    _profileSubscription = null;
    _userId = userId;
    _profile = userId == null ? null : _profileRepository.getProfile(userId);
    unawaited(_voiceService.setSpeechRate(speechRate.engineRate));
    notifyListeners();
    if (userId == null) return;
    // Follows changes made on the Profile & Accessibility screen or
    // restored from the cloud.
    _profileSubscription = _profileRepository.watchProfile(userId).listen((
      profile,
    ) {
      final rateChanged = profile.speechRate != _profile?.speechRate;
      _profile = profile;
      if (rateChanged) {
        unawaited(_voiceService.setSpeechRate(profile.speechRate.engineRate));
      }
      notifyListeners();
    });
  }

  Future<void> setLanguage(AppLanguage language) =>
      _voiceService.setLanguage(language.code);

  void speak(String text, {SpeechPriority priority = SpeechPriority.normal}) =>
      _voiceService.speak(text, priority: priority);

  Future<void> stop() => _voiceService.stop();

  Future<void> replay() => _voiceService.replay();

  Future<void> setSpeechRate(SpeechRate rate) async {
    await _voiceService.setSpeechRate(rate.engineRate);
    await _updateProfile((p) => p.copyWith(speechRate: rate));
  }

  Future<void> setAutomaticReading(bool enabled) =>
      _updateProfile((p) => p.copyWith(automaticReadingEnabled: enabled));

  /// Announces a scam warning from the AI subsystem before any of the
  /// suspicious content (FR5.10). The content itself is only read when
  /// automatic reading is enabled; otherwise it stays on screen.
  void announceScamWarning(String warningText, {String? suspiciousContent}) {
    speak(warningText, priority: SpeechPriority.scamWarning);
    if (suspiciousContent != null && automaticReadingEnabled) {
      speak(suspiciousContent, priority: SpeechPriority.message);
    }
  }

  Future<void> _updateProfile(UserProfile Function(UserProfile) change) async {
    final userId = _userId;
    if (userId == null) return;
    final updated = change(_profile ?? UserProfile(userId: userId));
    _profile = updated;
    notifyListeners();
    await _profileRepository.saveProfile(updated);
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    _subscription.cancel();
    super.dispose();
  }
}
