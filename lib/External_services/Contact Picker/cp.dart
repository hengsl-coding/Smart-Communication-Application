import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';

/// One contact the user picked from the phone.
class PickedContact {
  const PickedContact({required this.name, required this.phoneNumber});

  final String name;
  final String phoneNumber;
}

/// Gateway to Android's own contact picker (flutter_native_contact_picker,
/// an ACTION_PICK intent). The user chooses one person in the phone's
/// Contacts app and only that person's name and number come back, so the
/// app needs no contacts permission and never reads the whole contact list
/// (Chapter 2, Table 2.2.5.1: "Android Contact Picker").
class ContactPickerExternal {
  ContactPickerExternal([FlutterNativeContactPicker? picker])
    : _picker = picker ?? FlutterNativeContactPicker();

  final FlutterNativeContactPicker _picker;

  /// `null` when the user cancels or the contact has no phone number.
  Future<PickedContact?> pickContact() async {
    final contact = await _picker.selectPhoneNumber();
    if (contact == null) return null;
    final number =
        contact.selectedPhoneNumber ?? contact.phoneNumbers?.firstOrNull;
    if (number == null || number.trim().isEmpty) return null;
    return PickedContact(
      name: (contact.fullName ?? '').trim(),
      phoneNumber: number.trim(),
    );
  }
}
