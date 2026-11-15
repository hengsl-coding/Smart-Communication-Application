import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../Data_layer/repository/Contact Repository/contact.dart';
import '../../../Data_layer/repository/Contact Repository/phone_number.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/service/Picker Service/picker.dart';
import '../form_validators.dart';

/// Result of choosing a person from the phone's contacts.
enum ContactPickResult { filled, cancelled, failed }

/// Add / edit form state for one trusted contact.
class ContactFormViewModel extends ChangeNotifier {
  ContactFormViewModel({
    required this._contactRepository,
    required this.elderlyUserId,
    this.existing,
    this.isInitialSetup = false,
    this._uuid = const Uuid(),
    this._pickers,
  }) : name = existing?.name ?? '',
       relationship = existing?.relationshipLabel ?? '',
       phone = existing?.phoneNumber ?? '',
       // During initial safety setup the contact must be an emergency
       // contact and becomes primary by default (FR4.11).
       _isEmergencyContact =
           isInitialSetup || (existing?.isEmergencyContact ?? true),
       _isPrimary = existing?.isPrimary ?? isInitialSetup;

  final ContactRepository _contactRepository;
  final Uuid _uuid;
  final PickerService? _pickers;
  final String elderlyUserId;
  final TrustedContact? existing;
  final bool isInitialSetup;

  String name;
  String relationship;
  String phone;
  bool _isEmergencyContact;
  bool _isPrimary;
  bool _isSaving = false;
  ContactError? _saveError;
  bool _hasUnexpectedError = false;

  bool get isEditing => existing != null;

  /// Whether "Choose from phone contacts" is available.
  bool get canPickFromPhone => _pickers?.canPickContacts ?? false;

  /// Fills the name and number from one person the user picks in the
  /// phone's Contacts app (no contacts permission; Chapter 2 §2.2.5). The
  /// relationship is left for the user to choose.
  Future<ContactPickResult> pickFromPhone() async {
    final pickers = _pickers;
    if (pickers == null || !pickers.canPickContacts) {
      return ContactPickResult.failed;
    }
    final ChosenContact? picked;
    try {
      picked = await pickers.pickContact();
    } catch (e) {
      debugPrint('Contact picker failed: $e');
      return ContactPickResult.failed;
    }
    if (picked == null) return ContactPickResult.cancelled;
    if (picked.name.isNotEmpty) name = picked.name;
    phone = picked.phoneNumber;
    notifyListeners();
    return ContactPickResult.filled;
  }

  bool get isEmergencyContact => _isEmergencyContact;
  bool get isPrimary => _isPrimary;
  bool get isSaving => _isSaving;
  ContactError? get saveError => _saveError;
  bool get hasUnexpectedError => _hasUnexpectedError;

  /// The emergency switch is locked on during initial setup.
  bool get canChangeEmergency => !isInitialSetup;

  /// Only emergency contacts can be primary.
  bool get canChangePrimary => _isEmergencyContact;

  FieldError? get nameError => FormValidators.required(name);
  FieldError? get relationshipError => FormValidators.required(relationship);
  FieldError? get phoneError => FormValidators.phone(phone);

  bool get isValid =>
      nameError == null && relationshipError == null && phoneError == null;

  void setRelationship(String value) {
    relationship = value;
    notifyListeners();
  }

  void setEmergencyContact(bool value) {
    if (!canChangeEmergency) return;
    _isEmergencyContact = value;
    if (!value) _isPrimary = false;
    notifyListeners();
  }

  void setPrimary(bool value) {
    if (!canChangePrimary) return;
    _isPrimary = value;
    notifyListeners();
  }

  /// Returns `true` when the contact was stored.
  Future<bool> save() async {
    if (!isValid || _isSaving) return false;
    _isSaving = true;
    _saveError = null;
    _hasUnexpectedError = false;
    notifyListeners();

    final now = DateTime.now();
    final contact = TrustedContact(
      contactId: existing?.contactId ?? _uuid.v4(),
      elderlyUserId: elderlyUserId,
      name: name.trim(),
      relationshipLabel: relationship.trim(),
      phoneNumber: PhoneNumber.normalise(phone)!,
      isEmergencyContact: _isEmergencyContact,
      isPrimary: _isPrimary,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      await _contactRepository.saveContact(contact);
      return true;
    } on ContactException catch (e) {
      _saveError = e.error;
      return false;
    } on Exception {
      _hasUnexpectedError = true;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
