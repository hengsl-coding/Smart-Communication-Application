import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../Data_layer/repository/Contact Repository/contact.dart';
import '../../../Data_layer/repository/Contact Repository/phone_number.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/repository/User Repository/phone_directory.dart';
import '../../../Data_layer/service/Picker Service/picker.dart';
import '../form_validators.dart';

/// Result of choosing a person from the phone's contacts.
enum ContactPickResult { filled, cancelled, failed }

/// Whether the number typed belongs to a PulseChat account.
enum PhoneCheck {
  /// Not checked: no valid number yet, or no directory (on-device mode).
  none,
  checking,

  /// A PulseChat account uses it ([ContactFormViewModel.account]).
  onApp,

  /// No PulseChat account uses it: a phone-only contact.
  notOnApp,

  /// The directory could not be reached (offline).
  unknown,
}

/// Add / edit form state for one trusted contact.
class ContactFormViewModel extends ChangeNotifier {
  ContactFormViewModel({
    required this._contactRepository,
    required this.elderlyUserId,
    this.existing,
    this.isInitialSetup = false,
    this._uuid = const Uuid(),
    this._pickers,
    this._directory,
    this._share,
    this._checkDelay = const Duration(milliseconds: 600),
    this.ownPhone = '',
  }) : name = existing?.name ?? '',
       relationship = existing?.relationshipLabel ?? '',
       phone = existing?.phoneNumber ?? '',
       // During initial safety setup the contact must be an emergency
       // contact and becomes primary by default (FR4.11).
       _isEmergencyContact =
           isInitialSetup || (existing?.isEmergencyContact ?? true),
       _isPrimary = existing?.isPrimary ?? isInitialSetup;

  /// The user's own number: never saved as a contact's.
  final String ownPhone;

  final ContactRepository _contactRepository;
  final Uuid _uuid;
  final PickerService? _pickers;

  /// `null` in on-device mode.
  final PhoneDirectoryRepository? _directory;
  final Future<void> Function(String text)? _share;
  final Duration _checkDelay;
  Timer? _checkTimer;
  PhoneCheck _phoneCheck = PhoneCheck.none;
  DirectoryEntry? _account;

  /// Whether the number is on PulseChat, checked as it is typed.
  PhoneCheck get phoneCheck => _phoneCheck;

  /// The PulseChat account using the number, when [phoneCheck] is onApp.
  DirectoryEntry? get account => _account;

  /// The number was typed or changed: checked against PulseChat accounts
  /// once the user stops typing.
  void phoneChanged(String value) {
    phone = value;
    _checkTimer?.cancel();
    final hadResult = _phoneCheck != PhoneCheck.none;
    _phoneCheck = PhoneCheck.none;
    _account = null;
    if (_directory != null && FormValidators.contactPhone(value) == null) {
      _checkTimer = Timer(_checkDelay, () => unawaited(checkPhone()));
    }
    if (hadResult) notifyListeners();
  }

  /// Looks the number up now (also after picking from the phone).
  Future<void> checkPhone() async {
    final directory = _directory;
    final typed = phone;
    if (directory == null || phoneError != null) return;
    _phoneCheck = PhoneCheck.checking;
    notifyListeners();
    PhoneCheck result;
    DirectoryEntry? found;
    try {
      found = await directory.lookup(typed).timeout(const Duration(seconds: 8));
      result = found == null ? PhoneCheck.notOnApp : PhoneCheck.onApp;
    } catch (e) {
      debugPrint('Phone number not checked: $e');
      result = PhoneCheck.unknown;
    }
    // The number changed meanwhile: that one is checked instead.
    if (typed != phone || _disposed) return;
    _phoneCheck = result;
    _account = found;
    notifyListeners();
  }

  bool _disposed = false;

  /// Only people who use PulseChat can be added (with Firebase), in the
  /// first-time setup too (invite them if not); an existing contact can
  /// be edited as long as the number stays the same.
  bool get mustBeOnApp =>
      _directory != null &&
      (existing == null ||
          PhoneNumber.normalise(phone) != existing!.phoneNumber);

  /// Why the last save was refused: the number is not on PulseChat
  /// ([PhoneCheck.notOnApp]) or could not be checked ([PhoneCheck.unknown]).
  PhoneCheck? _refusedBecause;
  PhoneCheck? get refusedBecause => _refusedBecause;

  /// Opens the share sheet with an invitation to join PulseChat.
  Future<bool> invite(String text) async {
    final share = _share;
    if (share == null) return false;
    try {
      await share(text);
      return true;
    } catch (e) {
      debugPrint('Invitation not shared: $e');
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _checkTimer?.cancel();
    super.dispose();
  }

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
    phoneChanged(picked.phoneNumber);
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

  /// Numbers can be looked up among PulseChat accounts (with Firebase).
  bool get canLookUpNumbers => _directory != null;

  /// The name of the PulseChat account using the number, once found.
  String? get accountName {
    final found = _account?.name.trim() ?? '';
    return _phoneCheck == PhoneCheck.onApp && found.isNotEmpty ? found : null;
  }

  /// No name typed and the number is a PulseChat account: their account
  /// name is used, so there is nothing to type.
  bool get nameFromAccount => name.trim().isEmpty && accountName != null;

  FieldError? get nameError =>
      nameFromAccount ? null : FormValidators.required(name);
  FieldError? get relationshipError => FormValidators.required(relationship);
  FieldError? get phoneError {
    final error = FormValidators.contactPhone(phone);
    if (error != null) return error;
    // Their own number is not a contact.
    final own = PhoneNumber.normalise(ownPhone);
    return own != null && PhoneNumber.normalise(phone) == own
        ? FieldError.ownNumber
        : null;
  }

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

  /// The contact as stored by the last successful [save].
  TrustedContact? _saved;
  TrustedContact? get saved => _saved;

  /// Returns `true` when the contact was stored.
  Future<bool> save() async {
    // No name typed: the number is looked up first, as the account's name
    // may be used (Save pressed before the check finished).
    if (name.trim().isEmpty &&
        _directory != null &&
        phoneError == null &&
        _phoneCheck != PhoneCheck.onApp) {
      _checkTimer?.cancel();
      await checkPhone();
    }
    if (!isValid || _isSaving) return false;
    _refusedBecause = null;
    if (mustBeOnApp) {
      _checkTimer?.cancel();
      if (_phoneCheck != PhoneCheck.onApp) await checkPhone();
      if (_phoneCheck != PhoneCheck.onApp) {
        _refusedBecause = _phoneCheck == PhoneCheck.notOnApp
            ? PhoneCheck.notOnApp
            : PhoneCheck.unknown;
        notifyListeners();
        return false;
      }
    }
    _isSaving = true;
    _saveError = null;
    _hasUnexpectedError = false;
    notifyListeners();

    final now = DateTime.now();
    final contact = TrustedContact(
      contactId: existing?.contactId ?? _uuid.v4(),
      elderlyUserId: elderlyUserId,
      name: nameFromAccount ? accountName! : name.trim(),
      relationshipLabel: relationship.trim(),
      phoneNumber: PhoneNumber.normalise(phone)!,
      isEmergencyContact: _isEmergencyContact,
      isPrimary: _isPrimary,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    try {
      _saved = await _contactRepository.saveContact(contact);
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
