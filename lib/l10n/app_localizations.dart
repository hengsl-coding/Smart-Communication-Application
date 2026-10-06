import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ms.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ms'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart Communication'**
  String get appTitle;

  /// No description provided for @chooseLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get chooseLanguageTitle;

  /// No description provided for @chooseLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can change this later in Settings.'**
  String get chooseLanguageSubtitle;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageMalay.
  ///
  /// In en, this message translates to:
  /// **'Bahasa Melayu'**
  String get languageMalay;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginTitle;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @loginButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get loginButton;

  /// No description provided for @noAccountPrompt.
  ///
  /// In en, this message translates to:
  /// **'New here? Create an account'**
  String get noAccountPrompt;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get registerTitle;

  /// No description provided for @nameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get nameLabel;

  /// No description provided for @ageLabel.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get ageLabel;

  /// No description provided for @roleLabel.
  ///
  /// In en, this message translates to:
  /// **'I am a'**
  String get roleLabel;

  /// No description provided for @roleElderly.
  ///
  /// In en, this message translates to:
  /// **'Elderly user'**
  String get roleElderly;

  /// No description provided for @roleCaregiver.
  ///
  /// In en, this message translates to:
  /// **'Caregiver / family member'**
  String get roleCaregiver;

  /// No description provided for @registerButton.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get registerButton;

  /// No description provided for @errorRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get errorRequired;

  /// No description provided for @errorInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get errorInvalidEmail;

  /// No description provided for @errorWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get errorWeakPassword;

  /// No description provided for @errorInvalidAge.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid age.'**
  String get errorInvalidAge;

  /// No description provided for @errorInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid phone number, for example 012-345 6789.'**
  String get errorInvalidPhone;

  /// No description provided for @errorEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'This email is already registered.'**
  String get errorEmailInUse;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Incorrect email or password.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @safetySetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Safety setup'**
  String get safetySetupTitle;

  /// No description provided for @safetySetupIntro.
  ///
  /// In en, this message translates to:
  /// **'Add at least one trusted emergency contact. You can call them quickly when you need help.'**
  String get safetySetupIntro;

  /// No description provided for @addEmergencyContactButton.
  ///
  /// In en, this message translates to:
  /// **'Add emergency contact'**
  String get addEmergencyContactButton;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String homeGreeting(String name);

  /// No description provided for @sosLabel.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get sosLabel;

  /// No description provided for @sosHoldHint.
  ///
  /// In en, this message translates to:
  /// **'Press and hold for 2 seconds'**
  String get sosHoldHint;

  /// No description provided for @sosComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Emergency response will be added in a later version.'**
  String get sosComingSoon;

  /// No description provided for @callPrimaryButton.
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String callPrimaryButton(String name);

  /// No description provided for @tileContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get tileContacts;

  /// No description provided for @tileReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get tileReminders;

  /// No description provided for @tileSafeZone.
  ///
  /// In en, this message translates to:
  /// **'Safe Zone'**
  String get tileSafeZone;

  /// No description provided for @tileVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice assistant'**
  String get tileVoice;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @languageSetting.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageSetting;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @caregiverHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Caregiver'**
  String get caregiverHomeTitle;

  /// No description provided for @caregiverHomeBody.
  ///
  /// In en, this message translates to:
  /// **'Linked elderly users and their safety alerts will appear here once cloud sync is enabled.'**
  String get caregiverHomeBody;

  /// No description provided for @contactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Trusted contacts'**
  String get contactsTitle;

  /// No description provided for @addContact.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get addContact;

  /// No description provided for @editContact.
  ///
  /// In en, this message translates to:
  /// **'Edit contact'**
  String get editContact;

  /// No description provided for @noContacts.
  ///
  /// In en, this message translates to:
  /// **'No trusted contacts yet.'**
  String get noContacts;

  /// No description provided for @primaryBadge.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get primaryBadge;

  /// No description provided for @emergencyBadge.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergencyBadge;

  /// No description provided for @phoneOnlyBadge.
  ///
  /// In en, this message translates to:
  /// **'Phone only'**
  String get phoneOnlyBadge;

  /// No description provided for @callButton.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get callButton;

  /// No description provided for @editButton.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editButton;

  /// No description provided for @removeButton.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeButton;

  /// No description provided for @setPrimaryButton.
  ///
  /// In en, this message translates to:
  /// **'Make primary'**
  String get setPrimaryButton;

  /// No description provided for @relationshipLabel.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get relationshipLabel;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneLabel;

  /// No description provided for @emergencyContactSwitch.
  ///
  /// In en, this message translates to:
  /// **'Emergency contact'**
  String get emergencyContactSwitch;

  /// No description provided for @emergencyContactHint.
  ///
  /// In en, this message translates to:
  /// **'Can be called during emergencies'**
  String get emergencyContactHint;

  /// No description provided for @primaryContactSwitch.
  ///
  /// In en, this message translates to:
  /// **'Primary contact'**
  String get primaryContactSwitch;

  /// No description provided for @primaryContactHint.
  ///
  /// In en, this message translates to:
  /// **'Contacted first in an emergency'**
  String get primaryContactHint;

  /// No description provided for @saveButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveButton;

  /// No description provided for @cancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// No description provided for @relDaughter.
  ///
  /// In en, this message translates to:
  /// **'Daughter'**
  String get relDaughter;

  /// No description provided for @relSon.
  ///
  /// In en, this message translates to:
  /// **'Son'**
  String get relSon;

  /// No description provided for @relSpouse.
  ///
  /// In en, this message translates to:
  /// **'Spouse'**
  String get relSpouse;

  /// No description provided for @relSibling.
  ///
  /// In en, this message translates to:
  /// **'Sibling'**
  String get relSibling;

  /// No description provided for @relCaregiver.
  ///
  /// In en, this message translates to:
  /// **'Caregiver'**
  String get relCaregiver;

  /// No description provided for @relFriend.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get relFriend;

  /// No description provided for @errorDuplicatePhone.
  ///
  /// In en, this message translates to:
  /// **'This phone number is already used by another trusted contact.'**
  String get errorDuplicatePhone;

  /// No description provided for @errorLastEmergencyContact.
  ///
  /// In en, this message translates to:
  /// **'You need at least one emergency contact. Add another one before changing this contact.'**
  String get errorLastEmergencyContact;

  /// No description provided for @contactSaved.
  ///
  /// In en, this message translates to:
  /// **'Trusted contact saved successfully.'**
  String get contactSaved;

  /// No description provided for @contactRemoved.
  ///
  /// In en, this message translates to:
  /// **'Trusted contact removed successfully.'**
  String get contactRemoved;

  /// No description provided for @primaryUpdated.
  ///
  /// In en, this message translates to:
  /// **'Primary emergency contact updated successfully.'**
  String get primaryUpdated;

  /// No description provided for @contactSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to save the trusted contact. Please try again.'**
  String get contactSaveFailed;

  /// No description provided for @removeContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove contact?'**
  String get removeContactTitle;

  /// No description provided for @removeContactBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will be removed from your trusted contacts.'**
  String removeContactBody(String name);

  /// No description provided for @removePrimaryBody.
  ///
  /// In en, this message translates to:
  /// **'{name} is your primary emergency contact. Choose a new primary contact:'**
  String removePrimaryBody(String name);

  /// No description provided for @dialFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to open the phone dialler.'**
  String get dialFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ms'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ms':
      return AppLocalizationsMs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
