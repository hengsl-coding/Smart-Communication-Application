import 'package:image_picker/image_picker.dart';

/// Gateway to the phone's photo picker (image_picker). On Android 13+ the
/// system Photo Picker is used, so no storage permission is needed.
class ImagePickerExternal {
  ImagePickerExternal([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Lets the user choose a screenshot; `null` when they cancel.
  Future<String?> pickImagePath() async =>
      (await _picker.pickImage(source: ImageSource.gallery))?.path;
}
