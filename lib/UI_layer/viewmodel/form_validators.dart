import '../../Data_layer/repository/Contact Repository/phone_number.dart';

/// Field-level validation errors. ViewModels return these codes and the View
/// layer maps them to English or Bahasa Melayu text (`l10n_extensions.dart`).
enum FieldError {
  required,
  invalidEmail,
  weakPassword,
  invalidAge,
  invalidPhone,

  /// A valid number that looks typed at random (all one digit).
  unlikelyPhone,

  /// The user's own number, typed as a contact's.
  ownNumber,
  pastDateTime,
  locationRequired,
}

/// Validation rules shared by the form ViewModels.
abstract final class FormValidators {
  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  /// A new password needs at least this many characters (Firebase's own
  /// minimum is 6; 8 with a letter, a number and a symbol is the usual
  /// rule for real accounts).
  static const int minPasswordLength = 8;
  static final RegExp _letter = RegExp(r'[A-Za-z]');
  static final RegExp _digit = RegExp(r'[0-9]');
  static final RegExp _symbol = RegExp(r'[^A-Za-z0-9\s]');

  static FieldError? required(String? value) =>
      (value == null || value.trim().isEmpty) ? FieldError.required : null;

  static FieldError? email(String? value) {
    if (required(value) != null) return FieldError.required;
    return _email.hasMatch(value!.trim()) ? null : FieldError.invalidEmail;
  }

  /// A new password (sign-up, change password). Signing in only needs one
  /// typed, so older, shorter passwords still sign in.
  static FieldError? password(String? value) {
    if (value == null || value.isEmpty) return FieldError.required;
    final strong =
        value.length >= minPasswordLength &&
        _letter.hasMatch(value) &&
        _digit.hasMatch(value) &&
        _symbol.hasMatch(value);
    return strong ? null : FieldError.weakPassword;
  }

  static FieldError? age(String? value) {
    if (required(value) != null) return FieldError.required;
    final age = int.tryParse(value!.trim());
    return (age == null || age < 1 || age > 130) ? FieldError.invalidAge : null;
  }

  static FieldError? phone(String? value) {
    if (required(value) != null) return FieldError.required;
    return PhoneNumber.isValid(value!) ? null : FieldError.invalidPhone;
  }

  /// A contact's number: valid, and not obviously made up (012-222 2222).
  static FieldError? contactPhone(String? value) {
    final error = phone(value);
    if (error != null) return error;
    return PhoneNumber.looksMadeUp(PhoneNumber.normalise(value!)!)
        ? FieldError.unlikelyPhone
        : null;
  }
}
