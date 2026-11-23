import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_communication_app/Data_layer/repository/Profile Photo Repository/profile_photo.dart';
import 'package:smart_communication_app/Data_layer/service/Picker Service/picker.dart';
import 'package:smart_communication_app/UI_layer/viewmodel/User Profile ViewModel/profile_photo_viewmodel.dart';

import 'test_helpers.dart';

/// The cloud refuses a person's photo until [linked] (as the security
/// rules do before a caregiver link is accepted).
class _GuardedPhotos extends ProfilePhotoRepository {
  _GuardedPhotos(super.localDatabaseService);

  bool linked = false;
  final photo = Uint8List.fromList([0xFF, 0xD8, 1, 2, 3, 0xFF, 0xD9]);

  @override
  Stream<Uint8List?> watch(String userId) =>
      // Refused: the stream ends, as the real one does on an error.
      linked ? Stream.value(photo) : const Stream.empty();
}

void main() {
  test("a person's photo refused before they were linked shows once they "
      'are', () async {
    final photos = _GuardedPhotos(await createTestDatabase());
    final viewModel = ProfilePhotoViewModel(photos, const PickerService())
      ..attachUser('carer-1');

    // Shown on an invitation, before it is accepted: refused.
    expect(viewModel.photoOf('elder-1'), isNull);
    await pumpEventQueue();
    expect(viewModel.photoOf('elder-1'), isNull);

    // Accepted: asked for again, and it shows.
    photos.linked = true;
    viewModel.retryUnavailable();
    viewModel.photoOf('elder-1');
    await pumpEventQueue();
    expect(viewModel.photoOf('elder-1'), photos.photo);
    viewModel.dispose();
  });
}
