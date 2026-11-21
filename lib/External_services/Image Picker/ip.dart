import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Gateway to the phone's photo picker and camera (image_picker). On
/// Android 13+ the system Photo Picker is used, and the camera opens through
/// the phone's camera app, so neither needs a storage or camera permission.
class ImagePickerExternal {
  ImagePickerExternal([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Lets the user choose a screenshot; `null` when they cancel.
  Future<String?> pickImagePath() async =>
      (await _picker.pickImage(source: ImageSource.gallery))?.path;

  /// A photo of a meal for Gemini to estimate: smaller than a chat photo
  /// (at most 768 px, roughly 40–90 KB), plenty to see the food, and
  /// quick to upload on a slow connection. `null` when cancelled.
  Future<Uint8List?> pickFoodPhoto({required bool fromCamera}) async {
    final file = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 768,
      maxHeight: 768,
      imageQuality: 65,
    );
    return file?.readAsBytes();
  }

  /// A photo to send in a chat, from the gallery or the camera, reduced to
  /// at most 1280 px (a JPEG of roughly 100–300 KB). `null` when cancelled.
  Future<Uint8List?> pickChatPhoto({required bool fromCamera}) async {
    final file = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 70,
    );
    return file?.readAsBytes();
  }

  /// A profile photo from the gallery or the camera, already reduced to a
  /// small JPEG (at most 256 × 256) so it can be stored with the profile.
  /// `null` when the user cancels.
  Future<Uint8List?> pickProfilePhoto({required bool fromCamera}) async {
    final file = await _picker.pickImage(
      source: fromCamera ? ImageSource.camera : ImageSource.gallery,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 256,
      maxHeight: 256,
      imageQuality: 70,
    );
    return file?.readAsBytes();
  }
}
