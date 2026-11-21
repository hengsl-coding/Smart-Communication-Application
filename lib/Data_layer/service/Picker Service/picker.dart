import 'dart:typed_data';

import '../../../External_services/Contact Picker/cp.dart';
import '../../../External_services/File Picker/fp.dart';
import '../../../External_services/Image Picker/ip.dart';

/// A file the user chose to send.
class ChosenFile {
  const ChosenFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// One person chosen from the phone's contacts.
class ChosenContact {
  const ChosenContact({required this.name, required this.phoneNumber});

  final String name;
  final String phoneNumber;
}

/// The phone's own choosers: photos (gallery or camera), files, and one
/// person from the Contacts app, plus opening a received file. ViewModels
/// use this service instead of the gateways, like every other platform
/// feature. A chooser left out (`null`) is reported as unavailable.
class PickerService {
  const PickerService({this.images, this.files, this.contacts});

  final ImagePickerExternal? images;
  final FilesExternal? files;
  final ContactPickerExternal? contacts;

  bool get canPickPhotos => images != null;
  bool get canPickFiles => files != null;
  bool get canPickContacts => contacts != null;

  /// A chat photo (at most 1280 px); `null` when cancelled.
  Future<Uint8List?> pickChatPhoto({required bool fromCamera}) async =>
      images?.pickChatPhoto(fromCamera: fromCamera);

  /// A meal photo for its calories (at most 768 px); `null` when
  /// cancelled.
  Future<Uint8List?> pickFoodPhoto({required bool fromCamera}) async =>
      images?.pickFoodPhoto(fromCamera: fromCamera);

  /// A small profile photo (at most 256 × 256); `null` when cancelled.
  Future<Uint8List?> pickProfilePhoto({required bool fromCamera}) async =>
      images?.pickProfilePhoto(fromCamera: fromCamera);

  /// One file; `null` when cancelled.
  Future<ChosenFile?> pickFile() async {
    final file = await files?.pickFile();
    return file == null ? null : ChosenFile(name: file.name, bytes: file.bytes);
  }

  /// Opens [bytes] with the phone's viewer; `false` if nothing can open it.
  Future<bool> openFile(String name, Uint8List bytes) async =>
      await files?.open(name, bytes) ?? false;

  /// One person and their number; `null` when cancelled or no number.
  Future<ChosenContact?> pickContact() async {
    final contact = await contacts?.pickContact();
    return contact == null
        ? null
        : ChosenContact(name: contact.name, phoneNumber: contact.phoneNumber);
  }
}
