import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Profile Repository/profile.dart';
import '../../../Data_layer/repository/Profile Repository/user_profile.dart';

export '../../../Data_layer/repository/Profile Repository/user_profile.dart';
import '../../../Data_layer/service/Permission Service/permission.dart';

export '../../../Data_layer/service/Permission Service/permission.dart'
    show AppPermission;

/// User Profile Management (Heng Siang Lun, UC-05, FR5.1 – FR5.6): the
/// signed-in user's personal, accessibility, chatbot and scam-warning
/// preferences, and the device permission status (Figure 4.5.6).
///
/// Profiles belong to their user only (FR5.6): this ViewModel only ever
/// loads the signed-in user's profile, and the Firestore rules restrict
/// `user_profiles/{uid}` to that user.
class UserProfileViewModel extends ChangeNotifier {
  UserProfileViewModel(this._repository, this._permissions);

  final ProfileRepository _repository;
  final PermissionService _permissions;

  StreamSubscription<UserProfile>? _subscription;
  String? _userId;
  UserProfile? _profile;
  Map<AppPermission, bool> _permissionStatus = const {};

  UserProfile? get profile => _profile;

  /// App text size multiplier (1.0 when signed out).
  double get textScale => _profile?.textSize.factor ?? 1.0;
  bool get highContrast => _profile?.highContrast ?? false;
  String? get preferredName => _profile?.preferredName;
  List<String> get commonCommands => _profile?.commonCommands ?? const [];
  bool isGranted(AppPermission permission) =>
      _permissionStatus[permission] ?? false;

  void attachUser(String? userId) {
    if (userId == _userId) return;
    _subscription?.cancel();
    _userId = userId;
    _profile = userId == null ? null : _repository.getProfile(userId);
    notifyListeners();
    if (userId == null) return;
    _subscription = _repository.watchProfile(userId).listen((profile) {
      _profile = profile;
      notifyListeners();
    });
  }

  /// "My health details": height in cm and sex (`null` clears them).
  Future<void> setHealthDetails({int? heightCm, Sex? sex}) => _update(
    (p) => p.copyWith(
      heightCm: heightCm,
      clearHeight: heightCm == null,
      sex: sex,
      clearSex: sex == null,
    ),
  );

  Future<void> setPreferredName(String name) {
    final trimmed = name.trim();
    return _update(
      (p) => trimmed.isEmpty
          ? p.copyWith(clearPreferredName: true)
          : p.copyWith(preferredName: trimmed),
    );
  }

  Future<void> setTextSize(TextSizePreference size) =>
      _update((p) => p.copyWith(textSize: size));

  Future<void> setHighContrast(bool enabled) =>
      _update((p) => p.copyWith(highContrast: enabled));

  Future<void> setChatbotRepliesAloud(bool enabled) =>
      _update((p) => p.copyWith(chatbotRepliesAloud: enabled));

  /// The caregiver's AI Assistant carries out clear requests, or only
  /// shows buttons.
  Future<void> setAssistantActs(bool enabled) =>
      _update((p) => p.copyWith(assistantActs: enabled));

  Future<void> setScamWarningsAloud(bool enabled) =>
      _update((p) => p.copyWith(scamWarningsAloud: enabled));

  Future<void> setScamSuggestCaregiver(bool enabled) =>
      _update((p) => p.copyWith(scamSuggestCaregiver: enabled));

  /// Adds a favourite command; returns `false` when the list is full or it
  /// is already there.
  Future<bool> addCommonCommand(String command) async {
    final text = command.trim();
    final current = commonCommands;
    if (text.isEmpty ||
        current.length >= UserProfile.maxCommonCommands ||
        current.any((c) => c.toLowerCase() == text.toLowerCase())) {
      return false;
    }
    await _update((p) => p.copyWith(commonCommands: [...current, text]));
    return true;
  }

  Future<void> removeCommonCommand(String command) => _update(
    (p) => p.copyWith(
      commonCommands: [
        for (final c in p.commonCommands)
          if (c != command) c,
      ],
    ),
  );

  /// Reads the current permission status for the profile screen.
  Future<void> refreshPermissions() async {
    _permissionStatus = {
      for (final p in AppPermission.values) p: await _permissions.isGranted(p),
    };
    notifyListeners();
  }

  /// Asks for [permission], opening the phone settings if Android no longer
  /// shows the prompt.
  Future<void> requestPermission(AppPermission permission) async {
    final granted = await _permissions.request(permission);
    if (!granted) await _permissions.openSettings();
    await refreshPermissions();
  }

  Future<void> _update(UserProfile Function(UserProfile) change) async {
    final userId = _userId;
    if (userId == null) return;
    final updated = change(_profile ?? UserProfile(userId: userId));
    _profile = updated;
    notifyListeners();
    await _repository.saveProfile(updated);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
