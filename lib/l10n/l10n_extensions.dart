import 'package:flutter/widgets.dart';

import '../core/utils/validators.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/contacts/data/contact_repository.dart';
import 'app_localizations.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension FieldErrorText on FieldError {
  String message(AppLocalizations l10n) => switch (this) {
        FieldError.required => l10n.errorRequired,
        FieldError.invalidEmail => l10n.errorInvalidEmail,
        FieldError.weakPassword => l10n.errorWeakPassword,
        FieldError.invalidAge => l10n.errorInvalidAge,
        FieldError.invalidPhone => l10n.errorInvalidPhone,
      };
}

extension AuthErrorText on AuthError {
  String message(AppLocalizations l10n) => switch (this) {
        AuthError.emailInUse => l10n.errorEmailInUse,
        AuthError.invalidCredentials => l10n.errorInvalidCredentials,
      };
}

extension ContactErrorText on ContactError {
  String message(AppLocalizations l10n) => switch (this) {
        ContactError.duplicatePhone => l10n.errorDuplicatePhone,
        ContactError.lastEmergencyContact => l10n.errorLastEmergencyContact,
        ContactError.notFound => l10n.errorGeneric,
      };
}
