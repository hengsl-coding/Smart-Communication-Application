import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../Data_layer/repository/Profile Photo Repository/profile_photo.dart';
import '../../../Data_layer/service/Picker Service/picker.dart';

/// Profile photos: the signed-in user's own (pick from the gallery, take
/// with the camera, or remove) and those of the people they are linked to,
/// shown wherever a person's initial was shown before.
class ProfilePhotoViewModel extends ChangeNotifier {
  ProfilePhotoViewModel(this._repository, this._pickers);

  final ProfilePhotoRepository _repository;
  final PickerService _pickers;

  String? _userId;
  final Map<String, Uint8List?> _photos = {};
  final Map<String, StreamSubscription<Uint8List?>> _watching = {};

  /// Photos that could not be followed (for example refused before the
  /// person was linked); asked for again by [retryUnavailable].
  final Set<String> _unavailable = {};
  bool _isSaving = false;

  /// Once the user changes their own photo on this phone, this phone's copy
  /// wins; the cloud copy is only used to restore it on a new phone.
  bool _changedHere = false;

  bool get isSaving => _isSaving;
  Uint8List? get myPhoto => _userId == null ? null : photoOf(_userId!);

  /// The photo of [userId] (`null` = show the initial). Starts following it
  /// the first time it is asked for.
  Uint8List? photoOf(String userId) {
    if (userId.isEmpty) return null;
    if (!_watching.containsKey(userId)) {
      _photos[userId] = _repository.cached(userId);
      _watching[userId] = _repository.watch(userId).listen(
        (photo) {
          if (userId == _userId && _changedHere) return;
          if (!listEquals(_photos[userId], photo)) {
            _photos[userId] = photo;
            unawaited(_repository.keepCopy(userId, photo));
            notifyListeners();
          }
        },
        // The photo stopped being followed (refused or unreachable).
        onDone: () => _unavailable.add(userId),
      );
    }
    return _photos[userId];
  }

  /// Someone was linked or unlinked: photos refused before (a person
  /// shown on an invitation, before it was accepted) are asked for again.
  void retryUnavailable() {
    if (_unavailable.isEmpty) return;
    for (final userId in _unavailable) {
      _watching.remove(userId)?.cancel();
    }
    _unavailable.clear();
    notifyListeners();
  }

  void attachUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    for (final subscription in _watching.values) {
      subscription.cancel();
    }
    _watching.clear();
    _unavailable.clear();
    _photos.clear();
    _changedHere = false;
    notifyListeners();
  }

  /// Lets the user choose or take a new photo. Returns `false` if it could
  /// not be saved (cancelling is not a failure).
  Future<bool> pick({required bool fromCamera}) async {
    final userId = _userId;
    if (userId == null) return false;
    final Uint8List? bytes;
    try {
      bytes = await _pickers.pickProfilePhoto(fromCamera: fromCamera);
    } catch (e) {
      debugPrint('Photo picker failed: $e');
      return false;
    }
    if (bytes == null) return true;
    _changedHere = true;
    _isSaving = true;
    _photos[userId] = bytes;
    notifyListeners();
    try {
      await _repository.save(userId, bytes);
      return true;
    } catch (e) {
      debugPrint('Profile photo not saved: $e');
      _photos[userId] = _repository.cached(userId);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> remove() async {
    final userId = _userId;
    if (userId == null) return;
    _changedHere = true;
    _photos[userId] = null;
    notifyListeners();
    try {
      await _repository.remove(userId);
    } catch (e) {
      debugPrint('Profile photo not removed from the cloud: $e');
    }
  }

  @override
  void dispose() {
    for (final subscription in _watching.values) {
      subscription.cancel();
    }
    super.dispose();
  }
}
