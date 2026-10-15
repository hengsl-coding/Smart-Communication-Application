import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';

/// A file the user chose to send.
class PickedFile {
  const PickedFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Gateway to the phone's file chooser (file_picker) and to opening a
/// received file in the app that handles it (open_filex). The system file
/// chooser needs no storage permission.
class FilesExternal {
  const FilesExternal();

  /// Lets the user choose one file; `null` when they cancel.
  Future<PickedFile?> pickFile() async {
    final files = await FilePicker.pickFiles();
    final file = files.firstOrNull;
    if (file == null) return null;
    return PickedFile(name: file.name, bytes: await file.readAsBytes());
  }

  /// Saves [bytes] to the app's temporary folder and opens it with the
  /// phone's viewer for that kind of file. Returns `false` if nothing on the
  /// phone can open it.
  Future<bool> open(String name, Uint8List bytes) async {
    final folder = Directory('${Directory.systemTemp.path}/attachments');
    await folder.create(recursive: true);
    // Keep only the file name, never a path someone else chose.
    final safeName = name.split(RegExp(r'[\\/]')).last;
    final file = File('${folder.path}/$safeName');
    await file.writeAsBytes(bytes, flush: true);
    final result = await OpenFilex.open(file.path);
    return result.type == ResultType.done;
  }
}
