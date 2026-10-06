// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Smart Communication';

  @override
  String get chooseLanguageTitle => 'Choose your language';

  @override
  String get chooseLanguageSubtitle => 'You can change this later in Settings.';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageMalay => 'Bahasa Melayu';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get loginButton => 'Sign in';

  @override
  String get noAccountPrompt => 'New here? Create an account';

  @override
  String get registerTitle => 'Create account';

  @override
  String get nameLabel => 'Full name';

  @override
  String get ageLabel => 'Age';

  @override
  String get roleLabel => 'I am a';

  @override
  String get roleElderly => 'Elderly user';

  @override
  String get roleCaregiver => 'Caregiver / family member';

  @override
  String get registerButton => 'Create account';

  @override
  String get errorRequired => 'This field is required.';

  @override
  String get errorInvalidEmail => 'Please enter a valid email address.';

  @override
  String get errorWeakPassword => 'Password must be at least 6 characters.';

  @override
  String get errorInvalidAge => 'Please enter a valid age.';

  @override
  String get errorInvalidPhone =>
      'Please enter a valid phone number, for example 012-345 6789.';

  @override
  String get errorEmailInUse => 'This email is already registered.';

  @override
  String get errorInvalidCredentials => 'Incorrect email or password.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get safetySetupTitle => 'Safety setup';

  @override
  String get safetySetupIntro =>
      'Add at least one trusted emergency contact. You can call them quickly when you need help.';

  @override
  String get addEmergencyContactButton => 'Add emergency contact';

  @override
  String homeGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get sosLabel => 'SOS';

  @override
  String get sosHoldHint => 'Press and hold for 2 seconds';

  @override
  String get sosComingSoon =>
      'Emergency response will be added in a later version.';

  @override
  String callPrimaryButton(String name) {
    return 'Call $name';
  }

  @override
  String get tileContacts => 'Contacts';

  @override
  String get tileReminders => 'Reminders';

  @override
  String get tileSafeZone => 'Safe Zone';

  @override
  String get tileVoice => 'Voice assistant';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageSetting => 'Language';

  @override
  String get signOut => 'Sign out';

  @override
  String get caregiverHomeTitle => 'Caregiver';

  @override
  String get caregiverHomeBody =>
      'Linked elderly users and their safety alerts will appear here once cloud sync is enabled.';

  @override
  String get contactsTitle => 'Trusted contacts';

  @override
  String get addContact => 'Add contact';

  @override
  String get editContact => 'Edit contact';

  @override
  String get noContacts => 'No trusted contacts yet.';

  @override
  String get primaryBadge => 'Primary';

  @override
  String get emergencyBadge => 'Emergency';

  @override
  String get phoneOnlyBadge => 'Phone only';

  @override
  String get callButton => 'Call';

  @override
  String get editButton => 'Edit';

  @override
  String get removeButton => 'Remove';

  @override
  String get setPrimaryButton => 'Make primary';

  @override
  String get relationshipLabel => 'Relationship';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get emergencyContactSwitch => 'Emergency contact';

  @override
  String get emergencyContactHint => 'Can be called during emergencies';

  @override
  String get primaryContactSwitch => 'Primary contact';

  @override
  String get primaryContactHint => 'Contacted first in an emergency';

  @override
  String get saveButton => 'Save';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get relDaughter => 'Daughter';

  @override
  String get relSon => 'Son';

  @override
  String get relSpouse => 'Spouse';

  @override
  String get relSibling => 'Sibling';

  @override
  String get relCaregiver => 'Caregiver';

  @override
  String get relFriend => 'Friend';

  @override
  String get errorDuplicatePhone =>
      'This phone number is already used by another trusted contact.';

  @override
  String get errorLastEmergencyContact =>
      'You need at least one emergency contact. Add another one before changing this contact.';

  @override
  String get contactSaved => 'Trusted contact saved successfully.';

  @override
  String get contactRemoved => 'Trusted contact removed successfully.';

  @override
  String get primaryUpdated =>
      'Primary emergency contact updated successfully.';

  @override
  String get contactSaveFailed =>
      'Unable to save the trusted contact. Please try again.';

  @override
  String get removeContactTitle => 'Remove contact?';

  @override
  String removeContactBody(String name) {
    return '$name will be removed from your trusted contacts.';
  }

  @override
  String removePrimaryBody(String name) {
    return '$name is your primary emergency contact. Choose a new primary contact:';
  }

  @override
  String get dialFailed => 'Unable to open the phone dialler.';
}
