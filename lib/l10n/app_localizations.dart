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
  /// **'PulseChat'**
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

  /// No description provided for @errorPhoneInUse.
  ///
  /// In en, this message translates to:
  /// **'This phone number is already used by another PulseChat account. Each account needs its own number.'**
  String get errorPhoneInUse;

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

  /// No description provided for @careChatButtonHint.
  ///
  /// In en, this message translates to:
  /// **'Ask about caring for your family member or using PulseChat'**
  String get careChatButtonHint;

  /// No description provided for @careChatWelcome.
  ///
  /// In en, this message translates to:
  /// **'Hi! Ask me about looking after your family member (for example falls, meals, medicines or scams) or how to use PulseChat. In an emergency, call 999.'**
  String get careChatWelcome;

  /// No description provided for @careChatSuggestFalls.
  ///
  /// In en, this message translates to:
  /// **'How can I prevent falls at home?'**
  String get careChatSuggestFalls;

  /// No description provided for @careChatSuggestSafeZone.
  ///
  /// In en, this message translates to:
  /// **'How do Safe Zone alerts work?'**
  String get careChatSuggestSafeZone;

  /// No description provided for @careChatSuggestScams.
  ///
  /// In en, this message translates to:
  /// **'What scams target older people?'**
  String get careChatSuggestScams;

  /// No description provided for @careChatHint.
  ///
  /// In en, this message translates to:
  /// **'Ask anything'**
  String get careChatHint;

  /// No description provided for @careChatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get careChatSend;

  /// No description provided for @careChatThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking...'**
  String get careChatThinking;

  /// No description provided for @careChatContact.
  ///
  /// In en, this message translates to:
  /// **'Here is how to reach {name}:'**
  String careChatContact(String name);

  /// No description provided for @careChatOpenChat.
  ///
  /// In en, this message translates to:
  /// **'Chat with {name}'**
  String careChatOpenChat(String name);

  /// No description provided for @careSetSpeechRate.
  ///
  /// In en, this message translates to:
  /// **'Speaking speed'**
  String get careSetSpeechRate;

  /// No description provided for @careSetTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get careSetTextSize;

  /// No description provided for @careSetEmergencyAlerts.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s emergency alerts'**
  String careSetEmergencyAlerts(String name);

  /// No description provided for @careSetSafeZoneAlerts.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s Safe-Zone alerts'**
  String careSetSafeZoneAlerts(String name);

  /// No description provided for @careValueOn.
  ///
  /// In en, this message translates to:
  /// **'on'**
  String get careValueOn;

  /// No description provided for @careValueOff.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get careValueOff;

  /// No description provided for @careSettingDone.
  ///
  /// In en, this message translates to:
  /// **'Done: {setting} is now {value}.'**
  String careSettingDone(String setting, String value);

  /// No description provided for @careSettingFailed.
  ///
  /// In en, this message translates to:
  /// **'Sorry, I could not change {setting}. You can change it in Settings.'**
  String careSettingFailed(String setting);

  /// No description provided for @careSettingConfirmOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off {setting}? You would not be told if something happens to {name}.'**
  String careSettingConfirmOff(String setting, String name);

  /// No description provided for @careSettingTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get careSettingTurnOff;

  /// No description provided for @careSettingUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get careSettingUndo;

  /// No description provided for @careChatVideoCall.
  ///
  /// In en, this message translates to:
  /// **'Video call {name}'**
  String careChatVideoCall(String name);

  /// No description provided for @careDoingCall.
  ///
  /// In en, this message translates to:
  /// **'Calling {name}...'**
  String careDoingCall(String name);

  /// No description provided for @careDoingVideoCall.
  ///
  /// In en, this message translates to:
  /// **'Starting a video call with {name}...'**
  String careDoingVideoCall(String name);

  /// No description provided for @careDoingChat.
  ///
  /// In en, this message translates to:
  /// **'Opening your chat with {name}...'**
  String careDoingChat(String name);

  /// No description provided for @careDoingReport.
  ///
  /// In en, this message translates to:
  /// **'Opening {name}\'s report...'**
  String careDoingReport(String name);

  /// No description provided for @careDoingDetails.
  ///
  /// In en, this message translates to:
  /// **'Opening {name}\'s alerts and details...'**
  String careDoingDetails(String name);

  /// No description provided for @careDoingAskOk.
  ///
  /// In en, this message translates to:
  /// **'Asking {name}: Are you OK?'**
  String careDoingAskOk(String name);

  /// No description provided for @careAssistantActsSwitch.
  ///
  /// In en, this message translates to:
  /// **'Let it do what I ask'**
  String get careAssistantActsSwitch;

  /// No description provided for @careAssistantActsHint.
  ///
  /// In en, this message translates to:
  /// **'Call, video call, open chats and reports when you ask clearly. Off: it shows buttons instead.'**
  String get careAssistantActsHint;

  /// No description provided for @careAssistantAloudSwitch.
  ///
  /// In en, this message translates to:
  /// **'Read answers aloud'**
  String get careAssistantAloudSwitch;

  /// No description provided for @careChatOpenReport.
  ///
  /// In en, this message translates to:
  /// **'Open {name}\'s report'**
  String careChatOpenReport(String name);

  /// No description provided for @careChatOpenDetails.
  ///
  /// In en, this message translates to:
  /// **'{name}: alerts and details'**
  String careChatOpenDetails(String name);

  /// No description provided for @careChatListening.
  ///
  /// In en, this message translates to:
  /// **'Listening... ask your question'**
  String get careChatListening;

  /// No description provided for @careChatFailed.
  ///
  /// In en, this message translates to:
  /// **'Sorry, I could not answer just now.'**
  String get careChatFailed;

  /// No description provided for @careChatRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get careChatRetry;

  /// No description provided for @careChatClear.
  ///
  /// In en, this message translates to:
  /// **'Clear the chat'**
  String get careChatClear;

  /// No description provided for @careChatUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The AI Assistant is not available right now.'**
  String get careChatUnavailable;

  /// No description provided for @contactAccountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted their PulseChat account'**
  String get contactAccountDeleted;

  /// No description provided for @linkErrorNotCaregiver.
  ///
  /// In en, this message translates to:
  /// **'That account is not a caregiver account.'**
  String get linkErrorNotCaregiver;

  /// No description provided for @linkErrorNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'PulseChat could not do this right now. Please update the app, or try again later.'**
  String get linkErrorNotAllowed;

  /// No description provided for @inviteButton.
  ///
  /// In en, this message translates to:
  /// **'Invite to connect'**
  String get inviteButton;

  /// No description provided for @inviteNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get inviteNotNow;

  /// No description provided for @inviteCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel invitation'**
  String get inviteCancel;

  /// No description provided for @inviteSentBadge.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent'**
  String get inviteSentBadge;

  /// No description provided for @inviteOffer.
  ///
  /// In en, this message translates to:
  /// **'{name} uses PulseChat as a caregiver. Invite them to connect: once they accept, they get your safety alerts and can chat and call you in the app.'**
  String inviteOffer(String name);

  /// No description provided for @inviteSentNote.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent to {name}. They will be connected once they accept it in their app.'**
  String inviteSentNote(String name);

  /// No description provided for @inviteSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent to {name}'**
  String inviteSent(String name);

  /// No description provided for @inviteAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Invite {name} to connect?'**
  String inviteAskTitle(String name);

  /// No description provided for @inviteAskBody.
  ///
  /// In en, this message translates to:
  /// **'{name} uses PulseChat as a caregiver. Once they accept, they get your safety alerts and can chat and call you in the app. You can remove them at any time.'**
  String inviteAskBody(String name);

  /// No description provided for @invitationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get invitationsTitle;

  /// No description provided for @careInvitedYou.
  ///
  /// In en, this message translates to:
  /// **'{name} wants you as their caregiver'**
  String careInvitedYou(String name);

  /// No description provided for @invitationDetail.
  ///
  /// In en, this message translates to:
  /// **'Accept to get their safety alerts, and to chat and call in the app.'**
  String get invitationDetail;

  /// No description provided for @invitationAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get invitationAccept;

  /// No description provided for @invitationDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get invitationDecline;

  /// No description provided for @invitationAccepted.
  ///
  /// In en, this message translates to:
  /// **'You are now connected with {name}'**
  String invitationAccepted(String name);

  /// No description provided for @invitationFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not answer the invitation. Please try again.'**
  String get invitationFailed;

  /// No description provided for @contactAccountMissing.
  ///
  /// In en, this message translates to:
  /// **'Account not found'**
  String get contactAccountMissing;

  /// No description provided for @contactAccountMissingNote.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s PulseChat account can no longer be found, so they may have deleted it. If so, remove the link below; you can still phone them.'**
  String contactAccountMissingNote(String name);

  /// No description provided for @contactAccountDeletedNote.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted their PulseChat account, so chats, app calls and alerts to them have stopped. You can still phone them, or remove this contact.'**
  String contactAccountDeletedNote(String name);

  /// No description provided for @careAccountDeleted.
  ///
  /// In en, this message translates to:
  /// **'{name} deleted their PulseChat account and is no longer linked.'**
  String careAccountDeleted(String name);

  /// No description provided for @careDismiss.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get careDismiss;

  /// No description provided for @careNavHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get careNavHome;

  /// No description provided for @careNavAlerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get careNavAlerts;

  /// No description provided for @careAllWell.
  ///
  /// In en, this message translates to:
  /// **'Everyone is OK'**
  String get careAllWell;

  /// No description provided for @careAlertsNeedYou.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 alert needs you} other{{count} alerts need you}}'**
  String careAlertsNeedYou(int count);

  /// No description provided for @careTapToSee.
  ///
  /// In en, this message translates to:
  /// **'Tap to see'**
  String get careTapToSee;

  /// No description provided for @careNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs your attention'**
  String get careNeedsAttention;

  /// No description provided for @careCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get careCall;

  /// No description provided for @careChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get careChat;

  /// No description provided for @careDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get careDetails;

  /// No description provided for @careReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get careReportsTitle;

  /// No description provided for @careAlertsFor.
  ///
  /// In en, this message translates to:
  /// **'Alerts for {name}'**
  String careAlertsFor(String name);

  /// No description provided for @careAlertSettings.
  ///
  /// In en, this message translates to:
  /// **'Which alerts you get'**
  String get careAlertSettings;

  /// No description provided for @careNotSharing.
  ///
  /// In en, this message translates to:
  /// **'{name} has not shared their well-being with you.'**
  String careNotSharing(String name);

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

  /// No description provided for @remindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get remindersTitle;

  /// No description provided for @addReminder.
  ///
  /// In en, this message translates to:
  /// **'Add reminder'**
  String get addReminder;

  /// No description provided for @editReminder.
  ///
  /// In en, this message translates to:
  /// **'Edit reminder'**
  String get editReminder;

  /// No description provided for @noReminders.
  ///
  /// In en, this message translates to:
  /// **'No reminders yet. Tap \"Add reminder\" to create one.'**
  String get noReminders;

  /// No description provided for @categoryMedication.
  ///
  /// In en, this message translates to:
  /// **'Medication'**
  String get categoryMedication;

  /// No description provided for @categoryAppointment.
  ///
  /// In en, this message translates to:
  /// **'Appointment'**
  String get categoryAppointment;

  /// No description provided for @categoryDailyTask.
  ///
  /// In en, this message translates to:
  /// **'Daily task'**
  String get categoryDailyTask;

  /// No description provided for @reminderTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'What should I remind you about?'**
  String get reminderTitleLabel;

  /// No description provided for @reminderTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Blood pressure pill'**
  String get reminderTitleHint;

  /// No description provided for @reminderDetailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get reminderDetailsLabel;

  /// No description provided for @reminderDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 1 tablet after breakfast'**
  String get reminderDetailsHint;

  /// No description provided for @reminderDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get reminderDateLabel;

  /// No description provided for @reminderTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get reminderTimeLabel;

  /// No description provided for @repeatLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get repeatLabel;

  /// No description provided for @repeatOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get repeatOnce;

  /// No description provided for @repeatNone.
  ///
  /// In en, this message translates to:
  /// **'Don\'t repeat'**
  String get repeatNone;

  /// No description provided for @repeatWeeklyOn.
  ///
  /// In en, this message translates to:
  /// **'Every week on {weekday}'**
  String repeatWeeklyOn(Object weekday);

  /// No description provided for @calendarToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get calendarToday;

  /// No description provided for @calendarPrevMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get calendarPrevMonth;

  /// No description provided for @calendarNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get calendarNextMonth;

  /// No description provided for @calendarTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'Turned off'**
  String get calendarTurnedOff;

  /// No description provided for @routineWhat.
  ///
  /// In en, this message translates to:
  /// **'What is it?'**
  String get routineWhat;

  /// No description provided for @routineFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get routineFood;

  /// No description provided for @routineOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get routineOther;

  /// No description provided for @routineFoodNote.
  ///
  /// In en, this message translates to:
  /// **'When it rings, you will be asked for a photo of your meal. Gemini AI adds the calories to your Health tab.'**
  String get routineFoodNote;

  /// No description provided for @upcomingTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get upcomingTitle;

  /// No description provided for @nextAppointmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Next appointment'**
  String get nextAppointmentTitle;

  /// No description provided for @taskDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. In the park with Mei Ling'**
  String get taskDetailsHint;

  /// No description provided for @calendarTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a day to add an appointment.'**
  String get calendarTapHint;

  /// No description provided for @calendarTapAdd.
  ///
  /// In en, this message translates to:
  /// **'add an appointment'**
  String get calendarTapAdd;

  /// No description provided for @addChooserTitle.
  ///
  /// In en, this message translates to:
  /// **'What would you like to add?'**
  String get addChooserTitle;

  /// No description provided for @appointmentHint.
  ///
  /// In en, this message translates to:
  /// **'Seeing the doctor, meeting friends, or anything on a certain day.'**
  String get appointmentHint;

  /// No description provided for @newRoutineTitle.
  ///
  /// In en, this message translates to:
  /// **'New daily task'**
  String get newRoutineTitle;

  /// No description provided for @newAppointmentTitle.
  ///
  /// In en, this message translates to:
  /// **'New appointment'**
  String get newAppointmentTitle;

  /// No description provided for @appointmentTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. See Dr Lim'**
  String get appointmentTitleHint;

  /// No description provided for @appointmentNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Where, and notes'**
  String get appointmentNotesLabel;

  /// No description provided for @appointmentNotesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Klinik Kesihatan Cheras, bring IC'**
  String get appointmentNotesHint;

  /// No description provided for @calendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Appointments'**
  String get calendarTitle;

  /// No description provided for @appointmentAdd.
  ///
  /// In en, this message translates to:
  /// **'Add appointment'**
  String get appointmentAdd;

  /// No description provided for @routineTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily routine'**
  String get routineTitle;

  /// No description provided for @routineHint.
  ///
  /// In en, this message translates to:
  /// **'Medicine, meals, sleep time and anything else you do every day.'**
  String get routineHint;

  /// No description provided for @routineProgress.
  ///
  /// In en, this message translates to:
  /// **'Today: {done} of {total} done'**
  String routineProgress(int done, int total);

  /// No description provided for @routineEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing in your routine yet. Add medicine, meals, sleep time or anything else.'**
  String get routineEmpty;

  /// No description provided for @routineAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to daily routine'**
  String get routineAdd;

  /// No description provided for @routineMedicine.
  ///
  /// In en, this message translates to:
  /// **'Take medicine'**
  String get routineMedicine;

  /// No description provided for @routineBreakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get routineBreakfast;

  /// No description provided for @routineLunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get routineLunch;

  /// No description provided for @routineDinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get routineDinner;

  /// No description provided for @routineWalk.
  ///
  /// In en, this message translates to:
  /// **'Go for a walk'**
  String get routineWalk;

  /// No description provided for @routineSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep time'**
  String get routineSleep;

  /// No description provided for @mealPhotoButton.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of my meal'**
  String get mealPhotoButton;

  /// No description provided for @mealPhotoAsk.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of your meal?'**
  String get mealPhotoAsk;

  /// No description provided for @mealPhotoAskBody.
  ///
  /// In en, this message translates to:
  /// **'Gemini AI will work out the calories and add them to your Health tab.'**
  String get mealPhotoAskBody;

  /// No description provided for @mealPhotoLater.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get mealPhotoLater;

  /// No description provided for @mealPhotoNotify.
  ///
  /// In en, this message translates to:
  /// **'Open to take a photo of your meal'**
  String get mealPhotoNotify;

  /// No description provided for @calendarDayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no reminders} =1{1 reminder} other{{count} reminders}}'**
  String calendarDayCount(int count);

  /// No description provided for @repeatDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get repeatDaily;

  /// No description provided for @repeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get repeatWeekly;

  /// No description provided for @snoozeLabel.
  ///
  /// In en, this message translates to:
  /// **'Snooze for'**
  String get snoozeLabel;

  /// No description provided for @minutesLabel.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesLabel(int minutes);

  /// No description provided for @readAloudSwitch.
  ///
  /// In en, this message translates to:
  /// **'Read aloud when it rings'**
  String get readAloudSwitch;

  /// No description provided for @alarmSwitch.
  ///
  /// In en, this message translates to:
  /// **'Ring like an alarm'**
  String get alarmSwitch;

  /// No description provided for @alarmHint.
  ///
  /// In en, this message translates to:
  /// **'Full screen with the alarm sound, even when the phone is on silent. Rings for 1 minute until you answer.'**
  String get alarmHint;

  /// No description provided for @readAloudHint.
  ///
  /// In en, this message translates to:
  /// **'The reminder is spoken when you open it.'**
  String get readAloudHint;

  /// No description provided for @scheduleOnce.
  ///
  /// In en, this message translates to:
  /// **'Once on {date} at {time}'**
  String scheduleOnce(String date, String time);

  /// No description provided for @scheduleDaily.
  ///
  /// In en, this message translates to:
  /// **'Every day at {time}'**
  String scheduleDaily(String time);

  /// No description provided for @scheduleWeekly.
  ///
  /// In en, this message translates to:
  /// **'Every {weekday} at {time}'**
  String scheduleWeekly(String weekday, String time);

  /// No description provided for @nextReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Next reminder'**
  String get nextReminderTitle;

  /// No description provided for @nextAt.
  ///
  /// In en, this message translates to:
  /// **'Next: {when}'**
  String nextAt(String when);

  /// No description provided for @todayAt.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String todayAt(String time);

  /// No description provided for @tomorrowAt.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow, {time}'**
  String tomorrowAt(String time);

  /// No description provided for @reminderFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get reminderFinished;

  /// No description provided for @dueNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get dueNowTitle;

  /// No description provided for @takenButton.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get takenButton;

  /// No description provided for @completedButton.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get completedButton;

  /// No description provided for @snoozeButton.
  ///
  /// In en, this message translates to:
  /// **'Snooze {minutes} min'**
  String snoozeButton(int minutes);

  /// No description provided for @readAloudButton.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get readAloudButton;

  /// No description provided for @replayButton.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get replayButton;

  /// No description provided for @stopButton.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopButton;

  /// No description provided for @closeButton.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeButton;

  /// No description provided for @reminderSaved.
  ///
  /// In en, this message translates to:
  /// **'Reminder saved successfully.'**
  String get reminderSaved;

  /// No description provided for @reminderUpdated.
  ///
  /// In en, this message translates to:
  /// **'Reminder updated successfully.'**
  String get reminderUpdated;

  /// No description provided for @reminderDeleted.
  ///
  /// In en, this message translates to:
  /// **'Reminder deleted successfully.'**
  String get reminderDeleted;

  /// No description provided for @reminderSnoozed.
  ///
  /// In en, this message translates to:
  /// **'Reminder snoozed successfully.'**
  String get reminderSnoozed;

  /// No description provided for @markedTaken.
  ///
  /// In en, this message translates to:
  /// **'Marked as taken.'**
  String get markedTaken;

  /// No description provided for @markedDone.
  ///
  /// In en, this message translates to:
  /// **'Marked as done.'**
  String get markedDone;

  /// No description provided for @reminderScheduleFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to schedule the reminder. Please try again.'**
  String get reminderScheduleFailed;

  /// No description provided for @reminderNotFound.
  ///
  /// In en, this message translates to:
  /// **'This reminder is no longer available.'**
  String get reminderNotFound;

  /// No description provided for @errorPastDateTime.
  ///
  /// In en, this message translates to:
  /// **'Please choose a date and time in the future.'**
  String get errorPastDateTime;

  /// No description provided for @deleteReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete reminder?'**
  String get deleteReminderTitle;

  /// No description provided for @deleteReminderBody.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" and its future notifications will be deleted.'**
  String deleteReminderBody(String title);

  /// No description provided for @deleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteButton;

  /// No description provided for @notificationsOffBanner.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off. Reminders will only appear inside the app.'**
  String get notificationsOffBanner;

  /// No description provided for @allowNotificationsButton.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get allowNotificationsButton;

  /// No description provided for @reminderActiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder on'**
  String get reminderActiveLabel;

  /// No description provided for @reminderOffBadge.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get reminderOffBadge;

  /// No description provided for @statusTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get statusTaken;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get statusCompleted;

  /// No description provided for @statusSnoozedUntil.
  ///
  /// In en, this message translates to:
  /// **'Snoozed until {time}'**
  String statusSnoozedUntil(String time);

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Not done yet'**
  String get statusPending;

  /// No description provided for @reminderSpeech.
  ///
  /// In en, this message translates to:
  /// **'{category} reminder: {title}, at {time}.'**
  String reminderSpeech(String category, String title, String time);

  /// No description provided for @voiceSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice assistance'**
  String get voiceSettingsTitle;

  /// No description provided for @speechRateLabel.
  ///
  /// In en, this message translates to:
  /// **'Speaking speed'**
  String get speechRateLabel;

  /// No description provided for @speechRateSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow'**
  String get speechRateSlow;

  /// No description provided for @speechRateNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get speechRateNormal;

  /// No description provided for @speechRateFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get speechRateFast;

  /// No description provided for @autoReadSwitch.
  ///
  /// In en, this message translates to:
  /// **'Automatic reading'**
  String get autoReadSwitch;

  /// No description provided for @autoReadHint.
  ///
  /// In en, this message translates to:
  /// **'Speak reminders and alerts automatically'**
  String get autoReadHint;

  /// No description provided for @testVoiceButton.
  ///
  /// In en, this message translates to:
  /// **'Test voice'**
  String get testVoiceButton;

  /// No description provided for @testVoicePhrase.
  ///
  /// In en, this message translates to:
  /// **'Hello. I am your voice assistant.'**
  String get testVoicePhrase;

  /// No description provided for @speakingNow.
  ///
  /// In en, this message translates to:
  /// **'Speaking…'**
  String get speakingNow;

  /// No description provided for @voiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice Assistance is currently unavailable. The information remains available on screen.'**
  String get voiceUnavailable;

  /// No description provided for @speechRateUpdated.
  ///
  /// In en, this message translates to:
  /// **'Speech rate updated successfully.'**
  String get speechRateUpdated;

  /// No description provided for @readNameButton.
  ///
  /// In en, this message translates to:
  /// **'Read name'**
  String get readNameButton;

  /// No description provided for @contactSpeech.
  ///
  /// In en, this message translates to:
  /// **'{name}, your {relationship}.'**
  String contactSpeech(String name, String relationship);

  /// No description provided for @safeZoneIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up a Safe Zone?'**
  String get safeZoneIntroTitle;

  /// No description provided for @safeZoneIntroBody.
  ///
  /// In en, this message translates to:
  /// **'A Safe Zone is an area such as your home. The app can warn you when you leave it. You can also do this later.'**
  String get safeZoneIntroBody;

  /// No description provided for @setUpSafeZoneButton.
  ///
  /// In en, this message translates to:
  /// **'Set up Safe Zone'**
  String get setUpSafeZoneButton;

  /// No description provided for @skipForNowButton.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get skipForNowButton;

  /// No description provided for @editSafeZoneButton.
  ///
  /// In en, this message translates to:
  /// **'Edit Safe Zone'**
  String get editSafeZoneButton;

  /// No description provided for @noSafeZone.
  ///
  /// In en, this message translates to:
  /// **'No Safe Zone has been set up yet.'**
  String get noSafeZone;

  /// No description provided for @safeZoneNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name of this place'**
  String get safeZoneNameLabel;

  /// No description provided for @safeZoneDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get safeZoneDefaultName;

  /// No description provided for @safeZoneRadiusLabel.
  ///
  /// In en, this message translates to:
  /// **'Size of the area'**
  String get safeZoneRadiusLabel;

  /// No description provided for @safeZoneCentreLabel.
  ///
  /// In en, this message translates to:
  /// **'Centre of the area'**
  String get safeZoneCentreLabel;

  /// No description provided for @useCurrentLocationButton.
  ///
  /// In en, this message translates to:
  /// **'Use my current location'**
  String get useCurrentLocationButton;

  /// No description provided for @centreSetAt.
  ///
  /// In en, this message translates to:
  /// **'Set to your location at {time} (±{accuracy} m)'**
  String centreSetAt(String time, int accuracy);

  /// No description provided for @centreAlreadySet.
  ///
  /// In en, this message translates to:
  /// **'Centre already set. Tap the button to move it to where you are now.'**
  String get centreAlreadySet;

  /// No description provided for @centreNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set yet'**
  String get centreNotSet;

  /// No description provided for @errorLocationRequired.
  ///
  /// In en, this message translates to:
  /// **'Please set the centre using your current location.'**
  String get errorLocationRequired;

  /// No description provided for @startMonitoringSwitch.
  ///
  /// In en, this message translates to:
  /// **'Start monitoring now'**
  String get startMonitoringSwitch;

  /// No description provided for @safeZoneSaved.
  ///
  /// In en, this message translates to:
  /// **'Safe Zone saved successfully.'**
  String get safeZoneSaved;

  /// No description provided for @monitoringSwitch.
  ///
  /// In en, this message translates to:
  /// **'Safe-Zone monitoring'**
  String get monitoringSwitch;

  /// No description provided for @monitoringOnHint.
  ///
  /// In en, this message translates to:
  /// **'Checking your location every 15 seconds, also while you use other apps. It stops if you close the app from the recent-apps list.'**
  String get monitoringOnHint;

  /// No description provided for @monitoringOffHint.
  ///
  /// In en, this message translates to:
  /// **'Monitoring is off'**
  String get monitoringOffHint;

  /// No description provided for @statusInside.
  ///
  /// In en, this message translates to:
  /// **'You are inside {name}'**
  String statusInside(String name);

  /// No description provided for @statusLeaving.
  ///
  /// In en, this message translates to:
  /// **'You may be leaving {name}. Checking…'**
  String statusLeaving(String name);

  /// No description provided for @statusOutside.
  ///
  /// In en, this message translates to:
  /// **'You are outside {name}'**
  String statusOutside(String name);

  /// No description provided for @statusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your location…'**
  String get statusWaiting;

  /// No description provided for @mapStatusInside.
  ///
  /// In en, this message translates to:
  /// **'Inside {name}'**
  String mapStatusInside(Object name);

  /// No description provided for @mapStatusLeaving.
  ///
  /// In en, this message translates to:
  /// **'Leaving {name}?'**
  String mapStatusLeaving(Object name);

  /// No description provided for @mapStatusOutside.
  ///
  /// In en, this message translates to:
  /// **'Outside {name}'**
  String mapStatusOutside(Object name);

  /// No description provided for @mapStatusChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get mapStatusChecking;

  /// No description provided for @mapStatusOff.
  ///
  /// In en, this message translates to:
  /// **'Not watching'**
  String get mapStatusOff;

  /// No description provided for @mapShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show everything on the map'**
  String get mapShowAll;

  /// No description provided for @zoneFromHome.
  ///
  /// In en, this message translates to:
  /// **'{distance} from {name}'**
  String zoneFromHome(Object distance, Object name);

  /// No description provided for @zoneCheckedAt.
  ///
  /// In en, this message translates to:
  /// **'Checked {time}'**
  String zoneCheckedAt(Object time);

  /// No description provided for @zoneSizeOf.
  ///
  /// In en, this message translates to:
  /// **'Zone size {size}'**
  String zoneSizeOf(Object size);

  /// No description provided for @safePlacesTitle.
  ///
  /// In en, this message translates to:
  /// **'Safe places'**
  String get safePlacesTitle;

  /// No description provided for @safePlaceMain.
  ///
  /// In en, this message translates to:
  /// **'Main safe zone'**
  String get safePlaceMain;

  /// No description provided for @pickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Where is this place?'**
  String get pickerTitle;

  /// No description provided for @addPlaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a safe place'**
  String get addPlaceTitle;

  /// No description provided for @pickerSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search an address or place'**
  String get pickerSearchLabel;

  /// No description provided for @pickerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Klinik Kesihatan Setapak'**
  String get pickerSearchHint;

  /// No description provided for @pickerSearchButton.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get pickerSearchButton;

  /// No description provided for @pickerNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found. Try another name, or tap the map.'**
  String get pickerNothingFound;

  /// No description provided for @pickerTapHint.
  ///
  /// In en, this message translates to:
  /// **'Or tap the map to put the pin where the place is.'**
  String get pickerTapHint;

  /// No description provided for @pickerHere.
  ///
  /// In en, this message translates to:
  /// **'Where I am now'**
  String get pickerHere;

  /// No description provided for @pickerNothingYet.
  ///
  /// In en, this message translates to:
  /// **'No place chosen yet'**
  String get pickerNothingYet;

  /// No description provided for @pickerUse.
  ///
  /// In en, this message translates to:
  /// **'Use this place'**
  String get pickerUse;

  /// No description provided for @placeWhereLabel.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get placeWhereLabel;

  /// No description provided for @placeChooseButton.
  ///
  /// In en, this message translates to:
  /// **'Search or choose on the map'**
  String get placeChooseButton;

  /// No description provided for @placeHereOption.
  ///
  /// In en, this message translates to:
  /// **'Where I am now'**
  String get placeHereOption;

  /// No description provided for @centreChosen.
  ///
  /// In en, this message translates to:
  /// **'Set to: {place}'**
  String centreChosen(Object place);

  /// No description provided for @outingShopping.
  ///
  /// In en, this message translates to:
  /// **'Buying things'**
  String get outingShopping;

  /// No description provided for @outingMeal.
  ///
  /// In en, this message translates to:
  /// **'Eating with friends or family'**
  String get outingMeal;

  /// No description provided for @outingClinic.
  ///
  /// In en, this message translates to:
  /// **'At the clinic or hospital'**
  String get outingClinic;

  /// No description provided for @outingExercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise or a walk'**
  String get outingExercise;

  /// No description provided for @outingVisiting.
  ///
  /// In en, this message translates to:
  /// **'Visiting family or friends'**
  String get outingVisiting;

  /// No description provided for @outingPrayer.
  ///
  /// In en, this message translates to:
  /// **'At the mosque, temple or church'**
  String get outingPrayer;

  /// No description provided for @outingOther.
  ///
  /// In en, this message translates to:
  /// **'Out for something else'**
  String get outingOther;

  /// No description provided for @outingTitle.
  ///
  /// In en, this message translates to:
  /// **'Going out?'**
  String get outingTitle;

  /// No description provided for @outingHint.
  ///
  /// In en, this message translates to:
  /// **'Tell your family what you are doing. They will see where you are until you are back, so they do not worry.'**
  String get outingHint;

  /// No description provided for @outingForLabel.
  ///
  /// In en, this message translates to:
  /// **'For about'**
  String get outingForLabel;

  /// No description provided for @outingHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String outingHours(int hours);

  /// No description provided for @outingStart.
  ///
  /// In en, this message translates to:
  /// **'Tell my family'**
  String get outingStart;

  /// No description provided for @outingNow.
  ///
  /// In en, this message translates to:
  /// **'You told your family: {what}'**
  String outingNow(Object what);

  /// No description provided for @outingUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String outingUntil(Object time);

  /// No description provided for @outingSharing.
  ///
  /// In en, this message translates to:
  /// **'Your family can see where you are until you are back.'**
  String get outingSharing;

  /// No description provided for @outingBack.
  ///
  /// In en, this message translates to:
  /// **'I\'m back'**
  String get outingBack;

  /// No description provided for @outingExtend.
  ///
  /// In en, this message translates to:
  /// **'1 more hour'**
  String get outingExtend;

  /// No description provided for @zoneAtPlace.
  ///
  /// In en, this message translates to:
  /// **'At your safe place: {name}'**
  String zoneAtPlace(Object name);

  /// No description provided for @zoneNearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest safe place: {name}, {distance} away'**
  String zoneNearest(String name, String distance);

  /// No description provided for @zoneLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Your location'**
  String get zoneLocationLabel;

  /// No description provided for @zoneAccuracy.
  ///
  /// In en, this message translates to:
  /// **'accurate to about {metres} m'**
  String zoneAccuracy(Object metres);

  /// No description provided for @zoneCopyLocation.
  ///
  /// In en, this message translates to:
  /// **'Copy location'**
  String get zoneCopyLocation;

  /// No description provided for @zoneLocationCopied.
  ///
  /// In en, this message translates to:
  /// **'Location copied'**
  String get zoneLocationCopied;

  /// No description provided for @caregiverOutNow.
  ///
  /// In en, this message translates to:
  /// **'{name} is out: {what}'**
  String caregiverOutNow(Object name, Object what);

  /// No description provided for @caregiverOutDetail.
  ///
  /// In en, this message translates to:
  /// **'Until {until} · updated {updated}'**
  String caregiverOutDetail(Object until, Object updated);

  /// No description provided for @caregiverAlertSafeZoneOuting.
  ///
  /// In en, this message translates to:
  /// **'{name} left the Safe Zone: {what}'**
  String caregiverAlertSafeZoneOuting(Object name, Object what);

  /// No description provided for @distanceFromCentre.
  ///
  /// In en, this message translates to:
  /// **'About {distance} from the centre'**
  String distanceFromCentre(String distance);

  /// No description provided for @lastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last checked: {time}'**
  String lastChecked(String time);

  /// No description provided for @checkNowButton.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get checkNowButton;

  /// No description provided for @locationPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Location permission is required to use Safe-Zone Monitoring.'**
  String get locationPermissionRequired;

  /// No description provided for @locationServiceOff.
  ///
  /// In en, this message translates to:
  /// **'Location is turned off on this phone. Please turn it on.'**
  String get locationServiceOff;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Your current location cannot be detected. Please try again.'**
  String get locationUnavailable;

  /// No description provided for @locationInaccurate.
  ///
  /// In en, this message translates to:
  /// **'Your location is not accurate enough yet. Moving near a window or outdoors can help.'**
  String get locationInaccurate;

  /// No description provided for @openSettingsButton.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettingsButton;

  /// No description provided for @grantPermissionButton.
  ///
  /// In en, this message translates to:
  /// **'Grant permission'**
  String get grantPermissionButton;

  /// No description provided for @safeZoneExitWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning. You have moved outside your configured Safe Zone.'**
  String get safeZoneExitWarning;

  /// No description provided for @safeZoneAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'You have left {name}'**
  String safeZoneAlertTitle(String name);

  /// No description provided for @caregiverAlertsPending.
  ///
  /// In en, this message translates to:
  /// **'Caregiver alerts will be sent once a caregiver account is linked (needs cloud sync).'**
  String get caregiverAlertsPending;

  /// No description provided for @safeZoneHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Safe-Zone alerts'**
  String get safeZoneHistoryTitle;

  /// No description provided for @safeZoneExitAt.
  ///
  /// In en, this message translates to:
  /// **'Left the Safe Zone: {when}'**
  String safeZoneExitAt(String when);

  /// No description provided for @emergencyActivatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Emergency response activated.'**
  String get emergencyActivatedMessage;

  /// No description provided for @fallEmergencyActivatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Possible fall detected. Emergency response activated.'**
  String get fallEmergencyActivatedMessage;

  /// No description provided for @emergencyCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'Emergency response cancelled.'**
  String get emergencyCancelledMessage;

  /// No description provided for @possibleFallPrompt.
  ///
  /// In en, this message translates to:
  /// **'Possible fall detected. Are you OK? Tap I am OK to cancel. Help will be requested in {seconds} seconds.'**
  String possibleFallPrompt(int seconds);

  /// No description provided for @possibleFallTitle.
  ///
  /// In en, this message translates to:
  /// **'Possible fall detected'**
  String get possibleFallTitle;

  /// No description provided for @possibleFallQuestion.
  ///
  /// In en, this message translates to:
  /// **'Are you OK?'**
  String get possibleFallQuestion;

  /// No description provided for @countdownSecondsLabel.
  ///
  /// In en, this message translates to:
  /// **'seconds until help is requested'**
  String get countdownSecondsLabel;

  /// No description provided for @iAmOkButton.
  ///
  /// In en, this message translates to:
  /// **'I am OK'**
  String get iAmOkButton;

  /// No description provided for @sendHelpNowButton.
  ///
  /// In en, this message translates to:
  /// **'Send Help Now'**
  String get sendHelpNowButton;

  /// No description provided for @emergencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergencyTitle;

  /// No description provided for @emergencyProcessing.
  ///
  /// In en, this message translates to:
  /// **'Recording your emergency…'**
  String get emergencyProcessing;

  /// No description provided for @emergencyRecordedAt.
  ///
  /// In en, this message translates to:
  /// **'Emergency recorded at {time}'**
  String emergencyRecordedAt(String time);

  /// No description provided for @emergencyLocationSaved.
  ///
  /// In en, this message translates to:
  /// **'Your location was saved with the emergency.'**
  String get emergencyLocationSaved;

  /// No description provided for @emergencyLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Your location could not be found.'**
  String get emergencyLocationUnavailable;

  /// No description provided for @emergencyLocationPermissionMissing.
  ///
  /// In en, this message translates to:
  /// **'Location permission is not granted, so no location was saved.'**
  String get emergencyLocationPermissionMissing;

  /// No description provided for @emergencyLocationServiceOff.
  ///
  /// In en, this message translates to:
  /// **'Location is turned off, so no location was saved.'**
  String get emergencyLocationServiceOff;

  /// No description provided for @emergencyCallPrompt.
  ///
  /// In en, this message translates to:
  /// **'Tap Call to phone {name}.'**
  String emergencyCallPrompt(String name);

  /// No description provided for @emergencyPrimaryContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Your primary emergency contact'**
  String get emergencyPrimaryContactTitle;

  /// No description provided for @emergencyOtherContactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Other emergency contacts'**
  String get emergencyOtherContactsTitle;

  /// No description provided for @emergencyNoContact.
  ///
  /// In en, this message translates to:
  /// **'No emergency contact is set up. Please call someone for help.'**
  String get emergencyNoContact;

  /// No description provided for @emergencyAlertNotSent.
  ///
  /// In en, this message translates to:
  /// **'No caregiver app alert was sent: cloud alerts are not set up yet. Please call your contact.'**
  String get emergencyAlertNotSent;

  /// No description provided for @stopAlarmButton.
  ///
  /// In en, this message translates to:
  /// **'Stop alarm'**
  String get stopAlarmButton;

  /// No description provided for @imSafeNowButton.
  ///
  /// In en, this message translates to:
  /// **'I am safe now'**
  String get imSafeNowButton;

  /// No description provided for @tileFallDetection.
  ///
  /// In en, this message translates to:
  /// **'Fall detection'**
  String get tileFallDetection;

  /// No description provided for @statusOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get statusOn;

  /// No description provided for @statusOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get statusOff;

  /// No description provided for @fallDetectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Fall detection'**
  String get fallDetectionTitle;

  /// No description provided for @fallDetectionSwitch.
  ///
  /// In en, this message translates to:
  /// **'Detect possible falls'**
  String get fallDetectionSwitch;

  /// No description provided for @fallDetectionHint.
  ///
  /// In en, this message translates to:
  /// **'Uses the phone\'s motion sensors, also while you use other apps (a notification shows it is on). It stops if you close the app from the recent-apps list. If a possible fall is detected, you have 15 seconds to answer before help is requested.'**
  String get fallDetectionHint;

  /// No description provided for @fallDetectionDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This is a safety aid, not a medical device. It may miss some falls or react to other movements.'**
  String get fallDetectionDisclaimer;

  /// No description provided for @motionSensorsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Motion sensors are not available on this phone.'**
  String get motionSensorsUnavailable;

  /// No description provided for @motionCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Motion check'**
  String get motionCheckTitle;

  /// No description provided for @motionCheckHint.
  ///
  /// In en, this message translates to:
  /// **'Live sensor levels, used when calibrating fall detection.'**
  String get motionCheckHint;

  /// No description provided for @accelerationLevel.
  ///
  /// In en, this message translates to:
  /// **'Movement: {value} m/s²'**
  String accelerationLevel(String value);

  /// No description provided for @rotationLevel.
  ///
  /// In en, this message translates to:
  /// **'Rotation: {value} rad/s'**
  String rotationLevel(String value);

  /// No description provided for @peakLevels.
  ///
  /// In en, this message translates to:
  /// **'Highest so far: {acceleration} m/s², {rotation} rad/s'**
  String peakLevels(String acceleration, String rotation);

  /// No description provided for @resetPeaksButton.
  ///
  /// In en, this message translates to:
  /// **'Reset highest'**
  String get resetPeaksButton;

  /// No description provided for @turnOnToSeeLevels.
  ///
  /// In en, this message translates to:
  /// **'Turn on fall detection to see the sensor levels.'**
  String get turnOnToSeeLevels;

  /// No description provided for @commandNotUnderstood.
  ///
  /// In en, this message translates to:
  /// **'Sorry, I did not understand. Please try again or choose an example.'**
  String get commandNotUnderstood;

  /// No description provided for @commandFailed.
  ///
  /// In en, this message translates to:
  /// **'Sorry, that could not be done. Please try again.'**
  String get commandFailed;

  /// No description provided for @commandUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Sorry, that action is not supported.'**
  String get commandUnsupported;

  /// No description provided for @commandIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The request was incomplete, so nothing was done.'**
  String get commandIncomplete;

  /// No description provided for @askWhoToCall.
  ///
  /// In en, this message translates to:
  /// **'Who do you want to call?'**
  String get askWhoToCall;

  /// No description provided for @askWhichContactName.
  ///
  /// In en, this message translates to:
  /// **'Which contact\'s name should I read?'**
  String get askWhichContactName;

  /// No description provided for @askWhichMessage.
  ///
  /// In en, this message translates to:
  /// **'Which message should I read?'**
  String get askWhichMessage;

  /// No description provided for @askWhichNotification.
  ///
  /// In en, this message translates to:
  /// **'Which notification should I read?'**
  String get askWhichNotification;

  /// No description provided for @askWhichReminder.
  ///
  /// In en, this message translates to:
  /// **'Which reminder should I read?'**
  String get askWhichReminder;

  /// No description provided for @askSpeechRate.
  ///
  /// In en, this message translates to:
  /// **'Should I speak slowly, at normal speed or fast?'**
  String get askSpeechRate;

  /// No description provided for @callingContact.
  ///
  /// In en, this message translates to:
  /// **'Calling {name}.'**
  String callingContact(String name);

  /// No description provided for @contactNotFound.
  ///
  /// In en, this message translates to:
  /// **'I cannot find a contact called \"{name}\".'**
  String contactNotFound(String name);

  /// No description provided for @contactIdNotFound.
  ///
  /// In en, this message translates to:
  /// **'That contact cannot be found.'**
  String get contactIdNotFound;

  /// No description provided for @whichContact.
  ///
  /// In en, this message translates to:
  /// **'More than one contact matches \"{name}\". Which one?'**
  String whichContact(String name);

  /// No description provided for @contactNameSpeech.
  ///
  /// In en, this message translates to:
  /// **'{name}, your {relationship}.'**
  String contactNameSpeech(String name, String relationship);

  /// No description provided for @openingContacts.
  ///
  /// In en, this message translates to:
  /// **'Opening your contacts.'**
  String get openingContacts;

  /// No description provided for @messageNotFound.
  ///
  /// In en, this message translates to:
  /// **'That message cannot be found.'**
  String get messageNotFound;

  /// No description provided for @notificationNotFound.
  ///
  /// In en, this message translates to:
  /// **'That notification cannot be found.'**
  String get notificationNotFound;

  /// No description provided for @openingNewReminder.
  ///
  /// In en, this message translates to:
  /// **'Opening a new reminder. Please check the details and tap Save.'**
  String get openingNewReminder;

  /// No description provided for @openingReminders.
  ///
  /// In en, this message translates to:
  /// **'Opening your reminders.'**
  String get openingReminders;

  /// No description provided for @noRemindersFound.
  ///
  /// In en, this message translates to:
  /// **'You have no reminders.'**
  String get noRemindersFound;

  /// No description provided for @whichReminder.
  ///
  /// In en, this message translates to:
  /// **'More than one reminder matches. Which one?'**
  String get whichReminder;

  /// No description provided for @emergencyAlreadyActive.
  ///
  /// In en, this message translates to:
  /// **'The emergency response is already active.'**
  String get emergencyAlreadyActive;

  /// No description provided for @emergencyConfirmQuestion.
  ///
  /// In en, this message translates to:
  /// **'Do you want to start the emergency response? Tap Yes or No.'**
  String get emergencyConfirmQuestion;

  /// No description provided for @emergencyRequestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Emergency request cancelled.'**
  String get emergencyRequestCancelled;

  /// No description provided for @noSafeZoneSetUp.
  ///
  /// In en, this message translates to:
  /// **'You have not set up a Safe Zone yet.'**
  String get noSafeZoneSetUp;

  /// No description provided for @openingSafeZone.
  ///
  /// In en, this message translates to:
  /// **'Opening your Safe Zone.'**
  String get openingSafeZone;

  /// No description provided for @speechStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped speaking.'**
  String get speechStopped;

  /// No description provided for @nothingToReplay.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to repeat yet.'**
  String get nothingToReplay;

  /// No description provided for @replayingSpeech.
  ///
  /// In en, this message translates to:
  /// **'Repeating.'**
  String get replayingSpeech;

  /// No description provided for @speechRateChanged.
  ///
  /// In en, this message translates to:
  /// **'Speaking speed changed to {rate}.'**
  String speechRateChanged(String rate);

  /// No description provided for @scamWarningAnnounced.
  ///
  /// In en, this message translates to:
  /// **'Scam warning announced.'**
  String get scamWarningAnnounced;

  /// No description provided for @voiceCommandButton.
  ///
  /// In en, this message translates to:
  /// **'Voice command'**
  String get voiceCommandButton;

  /// No description provided for @voiceAssistantTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice assistant'**
  String get voiceAssistantTitle;

  /// No description provided for @voiceSimulatorNote.
  ///
  /// In en, this message translates to:
  /// **'Tap the microphone and say what you want to do, or type it below. The app only listens after you tap.'**
  String get voiceSimulatorNote;

  /// No description provided for @voiceCommandHint.
  ///
  /// In en, this message translates to:
  /// **'What should I do for you?'**
  String get voiceCommandHint;

  /// No description provided for @sendCommandButton.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendCommandButton;

  /// No description provided for @tryExamplesTitle.
  ///
  /// In en, this message translates to:
  /// **'Try saying'**
  String get tryExamplesTitle;

  /// No description provided for @youSaid.
  ///
  /// In en, this message translates to:
  /// **'You said: \"{text}\"'**
  String youSaid(String text);

  /// No description provided for @yesGetHelpButton.
  ///
  /// In en, this message translates to:
  /// **'Yes, get help'**
  String get yesGetHelpButton;

  /// No description provided for @noCancelButton.
  ///
  /// In en, this message translates to:
  /// **'No, cancel'**
  String get noCancelButton;

  /// No description provided for @integrationDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Integration details'**
  String get integrationDetailsTitle;

  /// No description provided for @requestFromAiLabel.
  ///
  /// In en, this message translates to:
  /// **'Request from the AI subsystem'**
  String get requestFromAiLabel;

  /// No description provided for @resultToAiLabel.
  ///
  /// In en, this message translates to:
  /// **'Result returned'**
  String get resultToAiLabel;

  /// No description provided for @exampleCallDaughter.
  ///
  /// In en, this message translates to:
  /// **'Call my daughter'**
  String get exampleCallDaughter;

  /// No description provided for @exampleCheckSafeZone.
  ///
  /// In en, this message translates to:
  /// **'Am I in my safe zone?'**
  String get exampleCheckSafeZone;

  /// No description provided for @exampleCreateReminder.
  ///
  /// In en, this message translates to:
  /// **'Remind me to take my medicine at 8 pm'**
  String get exampleCreateReminder;

  /// No description provided for @exampleNextReminder.
  ///
  /// In en, this message translates to:
  /// **'Read my next reminder'**
  String get exampleNextReminder;

  /// No description provided for @exampleSpeakSlower.
  ///
  /// In en, this message translates to:
  /// **'Speak slower'**
  String get exampleSpeakSlower;

  /// No description provided for @exampleRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat that'**
  String get exampleRepeat;

  /// No description provided for @exampleOpenContacts.
  ///
  /// In en, this message translates to:
  /// **'Open my contacts'**
  String get exampleOpenContacts;

  /// No description provided for @exampleHelp.
  ///
  /// In en, this message translates to:
  /// **'Help me'**
  String get exampleHelp;

  /// No description provided for @reminderNamedNotFound.
  ///
  /// In en, this message translates to:
  /// **'I cannot find a reminder called \"{name}\".'**
  String reminderNamedNotFound(String name);

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Please try again.'**
  String get errorNetwork;

  /// No description provided for @alertAcknowledgedBy.
  ///
  /// In en, this message translates to:
  /// **'Emergency alert acknowledged by {name}.'**
  String alertAcknowledgedBy(String name);

  /// No description provided for @alertNoLinkedCaregivers.
  ///
  /// In en, this message translates to:
  /// **'No linked caregiver account received this alert. Please call your contact.'**
  String get alertNoLinkedCaregivers;

  /// No description provided for @alertStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Alert to {name} is waiting to be delivered.'**
  String alertStatusPending(String name);

  /// No description provided for @alertStatusSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Alert delivered to {name}\'s phone. Waiting for {name} to acknowledge.'**
  String alertStatusSubmitted(String name);

  /// No description provided for @alertStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'The alert to {name} could not be delivered. Please call them.'**
  String alertStatusFailed(String name);

  /// No description provided for @alertStatusAcknowledged.
  ///
  /// In en, this message translates to:
  /// **'{name} has acknowledged your alert.'**
  String alertStatusAcknowledged(String name);

  /// No description provided for @caregiverAlertEmergency.
  ///
  /// In en, this message translates to:
  /// **'{name} needs help (SOS)'**
  String caregiverAlertEmergency(String name);

  /// No description provided for @caregiverAlertFall.
  ///
  /// In en, this message translates to:
  /// **'Possible fall: {name}'**
  String caregiverAlertFall(String name);

  /// No description provided for @caregiverAlertSafeZone.
  ///
  /// In en, this message translates to:
  /// **'{name} has left the Safe Zone'**
  String caregiverAlertSafeZone(String name);

  /// No description provided for @caregiverAlertBody.
  ///
  /// In en, this message translates to:
  /// **'Open the app to see the details and acknowledge the alert.'**
  String get caregiverAlertBody;

  /// No description provided for @caregiverNeedsCloud.
  ///
  /// In en, this message translates to:
  /// **'Caregiver features need cloud sync (Firebase), which is not set up in this version of the app.'**
  String get caregiverNeedsCloud;

  /// No description provided for @pushNotRegistered.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off on this phone, so alerts only appear while the app is open.'**
  String get pushNotRegistered;

  /// No description provided for @invitationText.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to link with you as their {relationship}. You will receive their safety alerts.'**
  String invitationText(String name, String relationship);

  /// No description provided for @acceptButton.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptButton;

  /// No description provided for @declineButton.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get declineButton;

  /// No description provided for @safetyAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Safety alerts'**
  String get safetyAlertsTitle;

  /// No description provided for @noSafetyAlerts.
  ///
  /// In en, this message translates to:
  /// **'No safety alerts.'**
  String get noSafetyAlerts;

  /// No description provided for @linkedElderlyTitle.
  ///
  /// In en, this message translates to:
  /// **'People you look after'**
  String get linkedElderlyTitle;

  /// No description provided for @noLinkedElderly.
  ///
  /// In en, this message translates to:
  /// **'No one is linked yet. Tap “Link an elderly user” and enter the email they registered with.'**
  String get noLinkedElderly;

  /// No description provided for @acknowledgeButton.
  ///
  /// In en, this message translates to:
  /// **'Acknowledge'**
  String get acknowledgeButton;

  /// No description provided for @alertAcknowledgedSnack.
  ///
  /// In en, this message translates to:
  /// **'Alert acknowledged. Their app will show that you responded.'**
  String get alertAcknowledgedSnack;

  /// No description provided for @acknowledgedAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Acknowledged at {time}'**
  String acknowledgedAtLabel(String time);

  /// No description provided for @alertMarkedSafe.
  ///
  /// In en, this message translates to:
  /// **'They marked themselves as safe.'**
  String get alertMarkedSafe;

  /// No description provided for @openLocationButton.
  ///
  /// In en, this message translates to:
  /// **'Open location in Maps'**
  String get openLocationButton;

  /// No description provided for @noLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location not available'**
  String get noLocationLabel;

  /// No description provided for @emergencyAlertsSwitch.
  ///
  /// In en, this message translates to:
  /// **'Emergency alerts'**
  String get emergencyAlertsSwitch;

  /// No description provided for @safeZoneAlertsSwitch.
  ///
  /// In en, this message translates to:
  /// **'Safe-Zone alerts'**
  String get safeZoneAlertsSwitch;

  /// No description provided for @caregiverLinkedBadge.
  ///
  /// In en, this message translates to:
  /// **'Caregiver app linked'**
  String get caregiverLinkedBadge;

  /// No description provided for @invitationPendingBadge.
  ///
  /// In en, this message translates to:
  /// **'Invitation pending'**
  String get invitationPendingBadge;

  /// No description provided for @linkCaregiverButton.
  ///
  /// In en, this message translates to:
  /// **'Link caregiver account'**
  String get linkCaregiverButton;

  /// No description provided for @linkCaregiverIntro.
  ///
  /// In en, this message translates to:
  /// **'{name} needs a caregiver account in this app. Enter the email address they registered with. They will be asked to accept.'**
  String linkCaregiverIntro(String name);

  /// No description provided for @linkCaregiverPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Once they accept, they receive your emergency and Safe-Zone alerts, including your location at that moment. You can remove the link at any time.'**
  String get linkCaregiverPrivacy;

  /// No description provided for @caregiverEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Caregiver\'s email'**
  String get caregiverEmailLabel;

  /// No description provided for @sendInvitationButton.
  ///
  /// In en, this message translates to:
  /// **'Send invitation'**
  String get sendInvitationButton;

  /// No description provided for @invitationSent.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent. Waiting for them to accept.'**
  String get invitationSent;

  /// No description provided for @revokeLinkButton.
  ///
  /// In en, this message translates to:
  /// **'Remove caregiver link'**
  String get revokeLinkButton;

  /// No description provided for @revokeLinkConfirm.
  ///
  /// In en, this message translates to:
  /// **'{name} will no longer receive your safety alerts. They stay in your contacts for calling.'**
  String revokeLinkConfirm(String name);

  /// No description provided for @linkRevoked.
  ///
  /// In en, this message translates to:
  /// **'Caregiver link removed.'**
  String get linkRevoked;

  /// No description provided for @linkErrorNotFound.
  ///
  /// In en, this message translates to:
  /// **'No account uses that email address.'**
  String get linkErrorNotFound;

  /// No description provided for @linkErrorOwnAccount.
  ///
  /// In en, this message translates to:
  /// **'You cannot link your own account.'**
  String get linkErrorOwnAccount;

  /// No description provided for @linkErrorAlreadyLinked.
  ///
  /// In en, this message translates to:
  /// **'You are already linked, or a request is waiting for approval.'**
  String get linkErrorAlreadyLinked;

  /// No description provided for @linkErrorUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not do that. Please check the internet connection and try again.'**
  String get linkErrorUnavailable;

  /// No description provided for @linkErrorNotElderly.
  ///
  /// In en, this message translates to:
  /// **'That account is not an elderly user\'s account.'**
  String get linkErrorNotElderly;

  /// No description provided for @linkElderlyButton.
  ///
  /// In en, this message translates to:
  /// **'Link an elderly user'**
  String get linkElderlyButton;

  /// No description provided for @linkElderlyIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter the email address the elderly person registered with in this app, your phone number and how you are related to them. They will be asked to approve.'**
  String get linkElderlyIntro;

  /// No description provided for @elderlyEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Their email'**
  String get elderlyEmailLabel;

  /// No description provided for @yourPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Your phone number'**
  String get yourPhoneLabel;

  /// No description provided for @yourRelationshipLabel.
  ///
  /// In en, this message translates to:
  /// **'You are their'**
  String get yourRelationshipLabel;

  /// No description provided for @sendRequestButton.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get sendRequestButton;

  /// No description provided for @requestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. Waiting for them to approve.'**
  String get requestSent;

  /// No description provided for @linkElderlyPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Once they approve, you receive their emergency and Safe-Zone alerts, including their location at that moment, and you can message each other. They can remove the link at any time.'**
  String get linkElderlyPrivacy;

  /// No description provided for @pendingRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get pendingRequestsTitle;

  /// No description provided for @pendingRequestText.
  ///
  /// In en, this message translates to:
  /// **'{name} has not approved your request yet. Ask them to open Contacts in their app.'**
  String pendingRequestText(String name);

  /// No description provided for @linkRequestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Link requests'**
  String get linkRequestsTitle;

  /// No description provided for @linkRequestText.
  ///
  /// In en, this message translates to:
  /// **'{name} wants to be linked as your {relationship}. They will receive your safety alerts and can message you.'**
  String linkRequestText(String name, String relationship);

  /// No description provided for @approveButton.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approveButton;

  /// No description provided for @requestApproved.
  ///
  /// In en, this message translates to:
  /// **'{name} is now linked and added to your contacts.'**
  String requestApproved(String name);

  /// No description provided for @requestDeclined.
  ///
  /// In en, this message translates to:
  /// **'Request declined.'**
  String get requestDeclined;

  /// No description provided for @cloudSyncOn.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync is on. Your records are backed up to your account.'**
  String get cloudSyncOn;

  /// No description provided for @cloudSyncOff.
  ///
  /// In en, this message translates to:
  /// **'On-device mode. Records stay on this phone only.'**
  String get cloudSyncOff;

  /// No description provided for @linkedAsRelationship.
  ///
  /// In en, this message translates to:
  /// **'You are their {relationship}'**
  String linkedAsRelationship(String relationship);

  /// No description provided for @calibrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Calibration trials'**
  String get calibrationTitle;

  /// No description provided for @calibrationIntro.
  ///
  /// In en, this message translates to:
  /// **'For development testers only. Choose the set, activity and phone placement, tap Record, then perform the movement. Keep the phone model and placement the same across trials. Elderly participants must not perform simulated falls.'**
  String get calibrationIntro;

  /// No description provided for @copyCsvButton.
  ///
  /// In en, this message translates to:
  /// **'Copy all trials as CSV'**
  String get copyCsvButton;

  /// No description provided for @csvCopied.
  ///
  /// In en, this message translates to:
  /// **'Trials copied as CSV. Paste them into a spreadsheet.'**
  String get csvCopied;

  /// No description provided for @trialSetCalibration.
  ///
  /// In en, this message translates to:
  /// **'Calibration set'**
  String get trialSetCalibration;

  /// No description provided for @trialSetValidation.
  ///
  /// In en, this message translates to:
  /// **'Validation set'**
  String get trialSetValidation;

  /// No description provided for @trialActivityLabel.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get trialActivityLabel;

  /// No description provided for @trialPlacementLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone placement'**
  String get trialPlacementLabel;

  /// No description provided for @recordTrialButton.
  ///
  /// In en, this message translates to:
  /// **'Record trial ({seconds} s)'**
  String recordTrialButton(int seconds);

  /// No description provided for @trialRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording… perform the movement now ({seconds})'**
  String trialRecording(int seconds);

  /// No description provided for @trialDetected.
  ///
  /// In en, this message translates to:
  /// **'Possible fall detected'**
  String get trialDetected;

  /// No description provided for @trialNotDetected.
  ///
  /// In en, this message translates to:
  /// **'No fall detected'**
  String get trialNotDetected;

  /// No description provided for @trialPeaks.
  ///
  /// In en, this message translates to:
  /// **'Peak {acceleration} m/s², {rotation} rad/s'**
  String trialPeaks(String acceleration, String rotation);

  /// No description provided for @trialHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recorded trials'**
  String get trialHistoryTitle;

  /// No description provided for @summaryDetection.
  ///
  /// In en, this message translates to:
  /// **'Falls detected: {detected}/{total} ({rate}) — target at least 90%'**
  String summaryDetection(int detected, int total, String rate);

  /// No description provided for @summaryFalseAlarms.
  ///
  /// In en, this message translates to:
  /// **'False alarms: {alarms}/{total} ({rate}) — target at most 10%'**
  String summaryFalseAlarms(int alarms, int total, String rate);

  /// No description provided for @summaryTrialCount.
  ///
  /// In en, this message translates to:
  /// **'Trials: {falls}/{minFalls} falls, {normal}/{minNormal} normal activities'**
  String summaryTrialCount(int falls, int minFalls, int normal, int minNormal);

  /// No description provided for @activityWalking.
  ///
  /// In en, this message translates to:
  /// **'Walking'**
  String get activityWalking;

  /// No description provided for @activitySittingDown.
  ///
  /// In en, this message translates to:
  /// **'Sitting down'**
  String get activitySittingDown;

  /// No description provided for @activityStandingUp.
  ///
  /// In en, this message translates to:
  /// **'Standing up'**
  String get activityStandingUp;

  /// No description provided for @activityLyingDown.
  ///
  /// In en, this message translates to:
  /// **'Lying down'**
  String get activityLyingDown;

  /// No description provided for @activityPhoneMoved.
  ///
  /// In en, this message translates to:
  /// **'Moving the phone'**
  String get activityPhoneMoved;

  /// No description provided for @activityPhonePutDown.
  ///
  /// In en, this message translates to:
  /// **'Putting the phone down'**
  String get activityPhonePutDown;

  /// No description provided for @activityFallForward.
  ///
  /// In en, this message translates to:
  /// **'Simulated fall (forward)'**
  String get activityFallForward;

  /// No description provided for @activityFallBackward.
  ///
  /// In en, this message translates to:
  /// **'Simulated fall (backward)'**
  String get activityFallBackward;

  /// No description provided for @activityFallSideways.
  ///
  /// In en, this message translates to:
  /// **'Simulated fall (sideways)'**
  String get activityFallSideways;

  /// No description provided for @placementTrouserPocket.
  ///
  /// In en, this message translates to:
  /// **'Trouser pocket'**
  String get placementTrouserPocket;

  /// No description provided for @placementHand.
  ///
  /// In en, this message translates to:
  /// **'In the hand'**
  String get placementHand;

  /// No description provided for @placementWaistBag.
  ///
  /// In en, this message translates to:
  /// **'Waist bag'**
  String get placementWaistBag;

  /// No description provided for @placementShirtPocket.
  ///
  /// In en, this message translates to:
  /// **'Shirt pocket'**
  String get placementShirtPocket;

  /// No description provided for @backgroundMonitoringTitle.
  ///
  /// In en, this message translates to:
  /// **'Safety monitoring is on'**
  String get backgroundMonitoringTitle;

  /// No description provided for @backgroundMonitoringBoth.
  ///
  /// In en, this message translates to:
  /// **'Fall detection and the Safe Zone keep working while you use other apps.'**
  String get backgroundMonitoringBoth;

  /// No description provided for @backgroundMonitoringFall.
  ///
  /// In en, this message translates to:
  /// **'Fall detection keeps working while you use other apps.'**
  String get backgroundMonitoringFall;

  /// No description provided for @backgroundMonitoringSafeZone.
  ///
  /// In en, this message translates to:
  /// **'The Safe Zone keeps being checked while you use other apps.'**
  String get backgroundMonitoringSafeZone;

  /// No description provided for @safeZoneNoCaregiverAlerts.
  ///
  /// In en, this message translates to:
  /// **'No caregiver gets Safe-Zone alerts yet. Link a caregiver account from your Contacts.'**
  String get safeZoneNoCaregiverAlerts;

  /// No description provided for @safeZoneCaregiverAlerts.
  ///
  /// In en, this message translates to:
  /// **'If you leave, {names} will get an alert in their app.'**
  String safeZoneCaregiverAlerts(String names);

  /// No description provided for @profileDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get profileDetailsTitle;

  /// No description provided for @preferredNameLabel.
  ///
  /// In en, this message translates to:
  /// **'What should the chatbot call you?'**
  String get preferredNameLabel;

  /// No description provided for @preferredNameHint.
  ///
  /// In en, this message translates to:
  /// **'For example \"Uncle Kow\". Leave empty to use your name.'**
  String get preferredNameHint;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Your profile has been updated successfully.'**
  String get profileSaved;

  /// No description provided for @profileInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please check the profile information and correct the invalid or missing details.'**
  String get profileInvalid;

  /// No description provided for @profileSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to save the profile changes. Please try again.'**
  String get profileSaveFailed;

  /// No description provided for @displaySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get displaySettingsTitle;

  /// No description provided for @textSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSizeLabel;

  /// No description provided for @textSizeStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get textSizeStandard;

  /// No description provided for @textSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get textSizeLarge;

  /// No description provided for @textSizeExtraLarge.
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get textSizeExtraLarge;

  /// No description provided for @highContrastSwitch.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get highContrastSwitch;

  /// No description provided for @highContrastHint.
  ///
  /// In en, this message translates to:
  /// **'Stronger colours and darker text'**
  String get highContrastHint;

  /// No description provided for @chatbotSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get chatbotSettingsTitle;

  /// No description provided for @chatbotAloudSwitch.
  ///
  /// In en, this message translates to:
  /// **'Read chat replies aloud'**
  String get chatbotAloudSwitch;

  /// No description provided for @scamSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Scam warnings'**
  String get scamSettingsTitle;

  /// No description provided for @scamAloudSwitch.
  ///
  /// In en, this message translates to:
  /// **'Speak scam warnings aloud'**
  String get scamAloudSwitch;

  /// No description provided for @scamCaregiverSwitch.
  ///
  /// In en, this message translates to:
  /// **'Suggest calling a trusted contact when a scam is likely'**
  String get scamCaregiverSwitch;

  /// No description provided for @commonCommandsTitle.
  ///
  /// In en, this message translates to:
  /// **'My favourite commands'**
  String get commonCommandsTitle;

  /// No description provided for @commonCommandsHint.
  ///
  /// In en, this message translates to:
  /// **'These appear as quick buttons in the AI Assistant.'**
  String get commonCommandsHint;

  /// No description provided for @commonCommandNotAdded.
  ///
  /// In en, this message translates to:
  /// **'This command is already in the list, or the list is full (6).'**
  String get commonCommandNotAdded;

  /// No description provided for @addCommonCommandButton.
  ///
  /// In en, this message translates to:
  /// **'Add command'**
  String get addCommonCommandButton;

  /// No description provided for @permissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone permissions'**
  String get permissionsTitle;

  /// No description provided for @permissionNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get permissionNotifications;

  /// No description provided for @permissionLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get permissionLocation;

  /// No description provided for @permissionMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get permissionMicrophone;

  /// No description provided for @permissionAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get permissionAllowed;

  /// No description provided for @permissionNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Not allowed'**
  String get permissionNotAllowed;

  /// No description provided for @allowButton.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allowButton;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @forgotPasswordButton.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPasswordButton;

  /// No description provided for @forgotPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot password'**
  String get forgotPasswordTitle;

  /// No description provided for @forgotPasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter the e-mail address of your account. We will send you a link to choose a new password.'**
  String get forgotPasswordIntro;

  /// No description provided for @sendResetLinkButton.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get sendResetLinkButton;

  /// No description provided for @resetLinkSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your e-mail'**
  String get resetLinkSentTitle;

  /// No description provided for @resetLinkSentBody.
  ///
  /// In en, this message translates to:
  /// **'If an account uses {email}, a link to choose a new password has been sent to it. Open the link, set your new password, then sign in here. Check your spam folder if you cannot find it.'**
  String resetLinkSentBody(String email);

  /// No description provided for @backToSignInButton.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get backToSignInButton;

  /// No description provided for @resendLinkButton.
  ///
  /// In en, this message translates to:
  /// **'Send the link again'**
  String get resendLinkButton;

  /// No description provided for @errorPasswordResetUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This needs cloud sign-in, which is not set up in this version of the app.'**
  String get errorPasswordResetUnavailable;

  /// No description provided for @changePasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePasswordTitle;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPasswordLabel;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Type the new password again'**
  String get confirmPasswordLabel;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'The two new passwords are not the same.'**
  String get passwordsDoNotMatch;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Your password has been changed.'**
  String get passwordChanged;

  /// No description provided for @openingChatbot.
  ///
  /// In en, this message translates to:
  /// **'Opening the well-being chat.'**
  String get openingChatbot;

  /// No description provided for @openingScamCheck.
  ///
  /// In en, this message translates to:
  /// **'Opening the scam check.'**
  String get openingScamCheck;

  /// No description provided for @openingProfile.
  ///
  /// In en, this message translates to:
  /// **'Opening your profile and settings.'**
  String get openingProfile;

  /// No description provided for @recognisedIntentLabel.
  ///
  /// In en, this message translates to:
  /// **'Recognised intent (AI subsystem)'**
  String get recognisedIntentLabel;

  /// No description provided for @tapToSpeak.
  ///
  /// In en, this message translates to:
  /// **'Tap to speak'**
  String get tapToSpeak;

  /// No description provided for @listeningTapToStop.
  ///
  /// In en, this message translates to:
  /// **'Listening… tap to stop'**
  String get listeningTapToStop;

  /// No description provided for @listeningHint.
  ///
  /// In en, this message translates to:
  /// **'Speak now…'**
  String get listeningHint;

  /// No description provided for @orTypeCommand.
  ///
  /// In en, this message translates to:
  /// **'Or type what you want to do:'**
  String get orTypeCommand;

  /// No description provided for @speechRecognised.
  ///
  /// In en, this message translates to:
  /// **'Speech recognised successfully.'**
  String get speechRecognised;

  /// No description provided for @micPermissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission is required to use voice input.'**
  String get micPermissionRequired;

  /// No description provided for @micPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission was denied. Please enable microphone access to continue.'**
  String get micPermissionDenied;

  /// No description provided for @speechUnclear.
  ///
  /// In en, this message translates to:
  /// **'Speech could not be recognised clearly. Please try again.'**
  String get speechUnclear;

  /// No description provided for @micCaptureFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to capture voice input. Please check your microphone and try again.'**
  String get micCaptureFailed;

  /// No description provided for @speechUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Speech recognition is currently unavailable. Please try again later.'**
  String get speechUnavailable;

  /// No description provided for @noSpeechDetected.
  ///
  /// In en, this message translates to:
  /// **'No speech was detected. Please try again.'**
  String get noSpeechDetected;

  /// No description provided for @chatbotTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get chatbotTitle;

  /// No description provided for @chatbotFab.
  ///
  /// In en, this message translates to:
  /// **'Chat with me'**
  String get chatbotFab;

  /// No description provided for @chatbotDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'Talk about how you feel, or ask me to do something, such as calling your family or setting a reminder. I always ask before doing it. I am not a doctor. In an emergency, press SOS or call 999.'**
  String get chatbotDisclaimer;

  /// No description provided for @chatbotGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello! I\'m here to chat or help. How are you feeling today?'**
  String get chatbotGreeting;

  /// No description provided for @chatbotGreetingNamed.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}! I\'m here to chat or help. How are you feeling today?'**
  String chatbotGreetingNamed(String name);

  /// No description provided for @chatbotHint.
  ///
  /// In en, this message translates to:
  /// **'Type a message…'**
  String get chatbotHint;

  /// No description provided for @chatbotQuickLonely.
  ///
  /// In en, this message translates to:
  /// **'I feel lonely'**
  String get chatbotQuickLonely;

  /// No description provided for @chatbotQuickWorried.
  ///
  /// In en, this message translates to:
  /// **'I am worried'**
  String get chatbotQuickWorried;

  /// No description provided for @chatbotQuickHappy.
  ///
  /// In en, this message translates to:
  /// **'I feel happy today'**
  String get chatbotQuickHappy;

  /// No description provided for @chatbotQuickDay.
  ///
  /// In en, this message translates to:
  /// **'I forgot what day it is'**
  String get chatbotQuickDay;

  /// No description provided for @chatbotNoContact.
  ///
  /// In en, this message translates to:
  /// **'Add a trusted contact to call them from here.'**
  String get chatbotNoContact;

  /// No description provided for @chatbotSupportLinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Support lines'**
  String get chatbotSupportLinesTitle;

  /// No description provided for @chatbotSupportBefrienders.
  ///
  /// In en, this message translates to:
  /// **'Befrienders KL (24 hours): 03-7627 2929'**
  String get chatbotSupportBefrienders;

  /// No description provided for @chatbotSupportTalianKasih.
  ///
  /// In en, this message translates to:
  /// **'Talian Kasih: 15999'**
  String get chatbotSupportTalianKasih;

  /// No description provided for @chatbotSupportEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency: 999'**
  String get chatbotSupportEmergency;

  /// No description provided for @chatbotGoToSos.
  ///
  /// In en, this message translates to:
  /// **'Go to the SOS button'**
  String get chatbotGoToSos;

  /// No description provided for @chatbotClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear conversation'**
  String get chatbotClearTitle;

  /// No description provided for @chatbotClearBody.
  ///
  /// In en, this message translates to:
  /// **'Delete all messages in this chat?'**
  String get chatbotClearBody;

  /// No description provided for @tileScamCheck.
  ///
  /// In en, this message translates to:
  /// **'Scam check'**
  String get tileScamCheck;

  /// No description provided for @scamCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Check for scams'**
  String get scamCheckTitle;

  /// No description provided for @scamCheckIntro.
  ///
  /// In en, this message translates to:
  /// **'Check a chat for scams, or let the app watch your chats for you. The app only gives advice: it never replies, blocks or pays for you.'**
  String get scamCheckIntro;

  /// No description provided for @scamAnalysisCompleted.
  ///
  /// In en, this message translates to:
  /// **'Scam analysis completed. Please review the detected risk level.'**
  String get scamAnalysisCompleted;

  /// No description provided for @scamRiskHigh.
  ///
  /// In en, this message translates to:
  /// **'High risk'**
  String get scamRiskHigh;

  /// No description provided for @scamRiskMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium risk'**
  String get scamRiskMedium;

  /// No description provided for @scamRiskLow.
  ///
  /// In en, this message translates to:
  /// **'Low risk'**
  String get scamRiskLow;

  /// No description provided for @scamHighWarning.
  ///
  /// In en, this message translates to:
  /// **'High scam risk detected. Do not share money, OTPs, passwords, or personal information.'**
  String get scamHighWarning;

  /// No description provided for @scamMediumWarning.
  ///
  /// In en, this message translates to:
  /// **'Possible scam. Do not reply, click links or pay until you have checked with someone you trust.'**
  String get scamMediumWarning;

  /// No description provided for @scamLowWarning.
  ///
  /// In en, this message translates to:
  /// **'Low scam risk detected. Please remain cautious when communicating with unknown contacts.'**
  String get scamLowWarning;

  /// No description provided for @scamReasonsTitle.
  ///
  /// In en, this message translates to:
  /// **'Why:'**
  String get scamReasonsTitle;

  /// No description provided for @scamReasonSensitive.
  ///
  /// In en, this message translates to:
  /// **'It asks for an OTP, PIN, password or personal details.'**
  String get scamReasonSensitive;

  /// No description provided for @scamReasonMoney.
  ///
  /// In en, this message translates to:
  /// **'It asks you to pay or transfer money.'**
  String get scamReasonMoney;

  /// No description provided for @scamReasonUrgent.
  ///
  /// In en, this message translates to:
  /// **'It rushes or threatens you (urgent, blocked account, police).'**
  String get scamReasonUrgent;

  /// No description provided for @scamReasonPrize.
  ///
  /// In en, this message translates to:
  /// **'It promises a prize or reward.'**
  String get scamReasonPrize;

  /// No description provided for @scamReasonLoan.
  ///
  /// In en, this message translates to:
  /// **'It offers a loan, an investment or easy money.'**
  String get scamReasonLoan;

  /// No description provided for @scamReasonImpersonation.
  ///
  /// In en, this message translates to:
  /// **'It claims to be from a bank, agency or courier.'**
  String get scamReasonImpersonation;

  /// No description provided for @scamReasonVerify.
  ///
  /// In en, this message translates to:
  /// **'It asks you to click, log in or verify your account.'**
  String get scamReasonVerify;

  /// No description provided for @scamReasonLink.
  ///
  /// In en, this message translates to:
  /// **'It contains a link.'**
  String get scamReasonLink;

  /// No description provided for @scamReasonOddLink.
  ///
  /// In en, this message translates to:
  /// **'The link is shortened or looks unusual.'**
  String get scamReasonOddLink;

  /// No description provided for @scamReasonUnknownNumber.
  ///
  /// In en, this message translates to:
  /// **'It contains a phone number that is not one of your contacts.'**
  String get scamReasonUnknownNumber;

  /// No description provided for @scamReasonUnknownSender.
  ///
  /// In en, this message translates to:
  /// **'The sender or caller is not one of your trusted contacts.'**
  String get scamReasonUnknownSender;

  /// No description provided for @scamReasonForeign.
  ///
  /// In en, this message translates to:
  /// **'The number is from overseas.'**
  String get scamReasonForeign;

  /// No description provided for @scamReasonHidden.
  ///
  /// In en, this message translates to:
  /// **'The number is hidden or unknown.'**
  String get scamReasonHidden;

  /// No description provided for @scamMatchedWords.
  ///
  /// In en, this message translates to:
  /// **'Found: {words}'**
  String scamMatchedWords(String words);

  /// No description provided for @scamTrustedSender.
  ///
  /// In en, this message translates to:
  /// **'{name} is one of your trusted contacts.'**
  String scamTrustedSender(String name);

  /// No description provided for @scamAskContact.
  ///
  /// In en, this message translates to:
  /// **'Ask {name} for help'**
  String scamAskContact(String name);

  /// No description provided for @scamUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Scam detection is currently unavailable. Please try again.'**
  String get scamUnavailable;

  /// No description provided for @scamInsufficient.
  ///
  /// In en, this message translates to:
  /// **'There is not enough information to analyse this communication. Please provide additional content.'**
  String get scamInsufficient;

  /// No description provided for @scamHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent checks'**
  String get scamHistoryTitle;

  /// No description provided for @scamReasonPersonal.
  ///
  /// In en, this message translates to:
  /// **'It asks for personal details such as your name, address or birth date.'**
  String get scamReasonPersonal;

  /// No description provided for @tileMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get tileMessages;

  /// No description provided for @messagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get messagesTitle;

  /// No description provided for @unreadMessages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new message} other{{count} new messages}}'**
  String unreadMessages(int count);

  /// No description provided for @messagesNeedCloud.
  ///
  /// In en, this message translates to:
  /// **'Messages need an online account. They are not available in on-device mode.'**
  String get messagesNeedCloud;

  /// No description provided for @messagesNoneElderly.
  ///
  /// In en, this message translates to:
  /// **'No one to message yet. When a family member or caregiver sends a link request from their app, approve it here, then you can message them.'**
  String get messagesNoneElderly;

  /// No description provided for @messagesNoneCaregiver.
  ///
  /// In en, this message translates to:
  /// **'Once an elderly user approves your link request, you can message them here.'**
  String get messagesNoneCaregiver;

  /// No description provided for @messagesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Messages are currently unavailable. Please check your internet connection.'**
  String get messagesUnavailable;

  /// No description provided for @conversationEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Say hello to {name}!'**
  String conversationEmpty(String name);

  /// No description provided for @messageHint.
  ///
  /// In en, this message translates to:
  /// **'Type or tap the microphone'**
  String get messageHint;

  /// No description provided for @messageSendFailed.
  ///
  /// In en, this message translates to:
  /// **'The message could not be sent. Please try again.'**
  String get messageSendFailed;

  /// No description provided for @messagesLinkEnded.
  ///
  /// In en, this message translates to:
  /// **'This link has ended, so you can no longer send messages.'**
  String get messagesLinkEnded;

  /// No description provided for @messageViaVoice.
  ///
  /// In en, this message translates to:
  /// **'Sent by voice'**
  String get messageViaVoice;

  /// No description provided for @messageSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get messageSent;

  /// No description provided for @messageRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get messageRead;

  /// No description provided for @checkForScamButton.
  ///
  /// In en, this message translates to:
  /// **'Check for scam'**
  String get checkForScamButton;

  /// No description provided for @newMessageTitle.
  ///
  /// In en, this message translates to:
  /// **'Message from {name}'**
  String newMessageTitle(String name);

  /// No description provided for @newMessageSpoken.
  ///
  /// In en, this message translates to:
  /// **'Message from {name}: {text}'**
  String newMessageSpoken(String name, String text);

  /// No description provided for @scamReasonBlocked.
  ///
  /// In en, this message translates to:
  /// **'You blocked this sender before.'**
  String get scamReasonBlocked;

  /// No description provided for @scamRiskScore.
  ///
  /// In en, this message translates to:
  /// **'Risk score: {score} / 100'**
  String scamRiskScore(int score);

  /// No description provided for @scamActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'What would you like to do?'**
  String get scamActionsTitle;

  /// No description provided for @scamExplainButton.
  ///
  /// In en, this message translates to:
  /// **'Explain this to me'**
  String get scamExplainButton;

  /// No description provided for @scamNotifyCaregiverButton.
  ///
  /// In en, this message translates to:
  /// **'Tell my family or caregiver'**
  String get scamNotifyCaregiverButton;

  /// No description provided for @scamCaregiverNotified.
  ///
  /// In en, this message translates to:
  /// **'Your family or caregiver has been told'**
  String get scamCaregiverNotified;

  /// No description provided for @scamBlockButton.
  ///
  /// In en, this message translates to:
  /// **'Block this sender'**
  String get scamBlockButton;

  /// No description provided for @scamSenderBlocked.
  ///
  /// In en, this message translates to:
  /// **'Sender blocked: future checks will warn you'**
  String get scamSenderBlocked;

  /// No description provided for @scamReportButton.
  ///
  /// In en, this message translates to:
  /// **'Report to the National Scam Response Centre (997)'**
  String get scamReportButton;

  /// No description provided for @scamReportInfo.
  ///
  /// In en, this message translates to:
  /// **'If you have lost money or shared bank details, call 997 and your bank straight away. You can also check a number or account at semakmule.rmp.gov.my.'**
  String get scamReportInfo;

  /// No description provided for @scamBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Blocked senders'**
  String get scamBlockedTitle;

  /// No description provided for @scamUnblockButton.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get scamUnblockButton;

  /// No description provided for @scamUnknownSender.
  ///
  /// In en, this message translates to:
  /// **'an unknown sender'**
  String get scamUnknownSender;

  /// No description provided for @scamCaregiverMessage.
  ///
  /// In en, this message translates to:
  /// **'Scam check: {level} message from {sender}. \"{excerpt}\" Could you help me check it?'**
  String scamCaregiverMessage(String level, String sender, String excerpt);

  /// No description provided for @scamTipSensitive.
  ///
  /// In en, this message translates to:
  /// **'Banks, the police and government offices never ask for your OTP, PIN, password or IC details by message or phone.'**
  String get scamTipSensitive;

  /// No description provided for @scamTipMoney.
  ///
  /// In en, this message translates to:
  /// **'Do not pay or transfer money to someone you have not met or cannot confirm.'**
  String get scamTipMoney;

  /// No description provided for @scamTipUrgent.
  ///
  /// In en, this message translates to:
  /// **'Scammers rush or frighten you so you do not stop to think. Take your time.'**
  String get scamTipUrgent;

  /// No description provided for @scamTipPrize.
  ///
  /// In en, this message translates to:
  /// **'You cannot win a prize you never entered, and real prizes never ask for a fee.'**
  String get scamTipPrize;

  /// No description provided for @scamTipLoan.
  ///
  /// In en, this message translates to:
  /// **'Easy loans, high returns and well-paid home jobs that ask for money first are common scams.'**
  String get scamTipLoan;

  /// No description provided for @scamTipImpersonation.
  ///
  /// In en, this message translates to:
  /// **'Call the bank, courier or agency on the number on their official website or your card, not the number in the message.'**
  String get scamTipImpersonation;

  /// No description provided for @scamTipLink.
  ///
  /// In en, this message translates to:
  /// **'Do not tap links in unexpected messages. Open the official app or website yourself.'**
  String get scamTipLink;

  /// No description provided for @scamTipUnknown.
  ///
  /// In en, this message translates to:
  /// **'This sender is not in your trusted contacts. Check with family before you reply.'**
  String get scamTipUnknown;

  /// No description provided for @scamTipBlocked.
  ///
  /// In en, this message translates to:
  /// **'You blocked this sender earlier because of a scam warning.'**
  String get scamTipBlocked;

  /// No description provided for @scamTipNone.
  ///
  /// In en, this message translates to:
  /// **'No common scam signs were found, but stay careful with people you do not know.'**
  String get scamTipNone;

  /// No description provided for @messageScamHigh.
  ///
  /// In en, this message translates to:
  /// **'Warning: this message looks like a scam. Do not share money or codes.'**
  String get messageScamHigh;

  /// No description provided for @messageScamMedium.
  ///
  /// In en, this message translates to:
  /// **'This message may be a scam. Check before you act.'**
  String get messageScamMedium;

  /// No description provided for @homeActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'What would you like to do?'**
  String get homeActionsTitle;

  /// No description provided for @chatbotCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Talk about how you feel, any time'**
  String get chatbotCardSubtitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stay connected and safe, every day.'**
  String get loginSubtitle;

  /// No description provided for @openAlertsLabel.
  ///
  /// In en, this message translates to:
  /// **'Open alerts'**
  String get openAlertsLabel;

  /// No description provided for @contactFormIntro.
  ///
  /// In en, this message translates to:
  /// **'Add someone you trust. You can call them with one tap, and the primary contact is called first in an emergency.'**
  String get contactFormIntro;

  /// No description provided for @contactDetailsSection.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get contactDetailsSection;

  /// No description provided for @contactEmergencySection.
  ///
  /// In en, this message translates to:
  /// **'In an emergency'**
  String get contactEmergencySection;

  /// No description provided for @reminderWhatSection.
  ///
  /// In en, this message translates to:
  /// **'What to remember'**
  String get reminderWhatSection;

  /// No description provided for @reminderWhenSection.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get reminderWhenSection;

  /// No description provided for @reminderAlertSection.
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get reminderAlertSection;

  /// No description provided for @safeZoneFormIntro.
  ///
  /// In en, this message translates to:
  /// **'Stand at the centre of the area, for example inside your home, then tap \"Use my current location\".'**
  String get safeZoneFormIntro;

  /// No description provided for @emergencyStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'What has happened'**
  String get emergencyStatusTitle;

  /// No description provided for @changePasswordIntro.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password, then choose a new one with at least 6 characters.'**
  String get changePasswordIntro;

  /// No description provided for @chatbotMessageRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a message before sending.'**
  String get chatbotMessageRequired;

  /// No description provided for @fallWillNotify.
  ///
  /// In en, this message translates to:
  /// **'{relationship} · Primary contact will be notified'**
  String fallWillNotify(String relationship);

  /// No description provided for @navChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get navChats;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning,'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon,'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening,'**
  String get greetingEvening;

  /// No description provided for @homeSafeZoneNotSet.
  ///
  /// In en, this message translates to:
  /// **'Set up your Safe Zone'**
  String get homeSafeZoneNotSet;

  /// No description provided for @wellbeingChatLabel.
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get wellbeingChatLabel;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Communication and safety support'**
  String get appTagline;

  /// No description provided for @distanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get distanceLabel;

  /// No description provided for @lastCheckedLabel.
  ///
  /// In en, this message translates to:
  /// **'Last checked'**
  String get lastCheckedLabel;

  /// No description provided for @detailPlaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get detailPlaceLabel;

  /// No description provided for @detailSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Area size'**
  String get detailSizeLabel;

  /// No description provided for @chatbotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Talk, or ask me to call, remind or check'**
  String get chatbotSubtitle;

  /// No description provided for @youSaidLabel.
  ///
  /// In en, this message translates to:
  /// **'You said'**
  String get youSaidLabel;

  /// No description provided for @profileSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile & settings'**
  String get profileSettingsTitle;

  /// No description provided for @alertDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Safety alert'**
  String get alertDetailTitle;

  /// No description provided for @alertNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs your attention now'**
  String get alertNeedsAttention;

  /// No description provided for @alertDetectedAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Detected at'**
  String get alertDetectedAtLabel;

  /// No description provided for @alertLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get alertLocationLabel;

  /// No description provided for @alertLocationShared.
  ///
  /// In en, this message translates to:
  /// **'Shared with the alert'**
  String get alertLocationShared;

  /// No description provided for @noOpenAlerts.
  ///
  /// In en, this message translates to:
  /// **'No open alerts'**
  String get noOpenAlerts;

  /// No description provided for @alertSending.
  ///
  /// In en, this message translates to:
  /// **'Sending the alert to your caregivers…'**
  String get alertSending;

  /// No description provided for @safeZoneCaregiversAlerted.
  ///
  /// In en, this message translates to:
  /// **'{names} has been sent an alert in their app.'**
  String safeZoneCaregiversAlerted(String names);

  /// No description provided for @islandOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get islandOpen;

  /// No description provided for @profilePhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get profilePhotoTitle;

  /// No description provided for @profilePhotoGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from photos'**
  String get profilePhotoGallery;

  /// No description provided for @profilePhotoCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get profilePhotoCamera;

  /// No description provided for @profilePhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get profilePhotoRemove;

  /// No description provided for @profilePhotoChange.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get profilePhotoChange;

  /// No description provided for @profilePhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be saved. Please try again.'**
  String get profilePhotoFailed;

  /// No description provided for @voiceUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice is not available'**
  String get voiceUnavailableTitle;

  /// No description provided for @voiceUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Everything is still shown on screen.'**
  String get voiceUnavailableBody;

  /// No description provided for @attachTooltip.
  ///
  /// In en, this message translates to:
  /// **'Attach a photo or file'**
  String get attachTooltip;

  /// No description provided for @cameraTooltip.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get cameraTooltip;

  /// No description provided for @attachSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Send a photo or file'**
  String get attachSheetTitle;

  /// No description provided for @attachPhoto.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get attachPhoto;

  /// No description provided for @attachCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get attachCamera;

  /// No description provided for @attachFile.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get attachFile;

  /// No description provided for @attachmentTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This is too large to send. Photos and files can be up to 500 KB.'**
  String get attachmentTooLarge;

  /// No description provided for @fileOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'This file cannot be opened on this phone.'**
  String get fileOpenFailed;

  /// No description provided for @photoPreview.
  ///
  /// In en, this message translates to:
  /// **'📷 Photo'**
  String get photoPreview;

  /// No description provided for @filePreview.
  ///
  /// In en, this message translates to:
  /// **'📎 {name}'**
  String filePreview(String name);

  /// No description provided for @photoSpoken.
  ///
  /// In en, this message translates to:
  /// **'A photo'**
  String get photoSpoken;

  /// No description provided for @fileSpoken.
  ///
  /// In en, this message translates to:
  /// **'A file: {name}'**
  String fileSpoken(String name);

  /// No description provided for @openPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to see the photo'**
  String get openPhotoHint;

  /// No description provided for @closePhoto.
  ///
  /// In en, this message translates to:
  /// **'Close photo'**
  String get closePhoto;

  /// No description provided for @chatHint.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get chatHint;

  /// No description provided for @pickFromPhoneContacts.
  ///
  /// In en, this message translates to:
  /// **'Choose from phone contacts'**
  String get pickFromPhoneContacts;

  /// No description provided for @pickFromPhoneContactsHint.
  ///
  /// In en, this message translates to:
  /// **'Pick one person from your phone. Only that person\'s name and number are used.'**
  String get pickFromPhoneContactsHint;

  /// No description provided for @pickedFromPhoneContacts.
  ///
  /// In en, this message translates to:
  /// **'Name and number filled in. Please choose the relationship.'**
  String get pickedFromPhoneContacts;

  /// No description provided for @pickFromPhoneContactsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open your phone contacts. Please type the details.'**
  String get pickFromPhoneContactsFailed;

  /// No description provided for @tapToSpeakSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask me to do a task'**
  String get tapToSpeakSubtitle;

  /// No description provided for @wellbeingChatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Talk, or ask me to do something'**
  String get wellbeingChatSubtitle;

  /// No description provided for @chatbotSpeakTooltip.
  ///
  /// In en, this message translates to:
  /// **'Say your message'**
  String get chatbotSpeakTooltip;

  /// No description provided for @alertMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Where {name} was'**
  String alertMapTitle(String name);

  /// No description provided for @alertMapOutsideBy.
  ///
  /// In en, this message translates to:
  /// **'About {distance} outside the Safe Zone'**
  String alertMapOutsideBy(String distance);

  /// No description provided for @alertMapLegendZone.
  ///
  /// In en, this message translates to:
  /// **'Safe Zone'**
  String get alertMapLegendZone;

  /// No description provided for @alertMapLegendCentre.
  ///
  /// In en, this message translates to:
  /// **'Centre (home)'**
  String get alertMapLegendCentre;

  /// No description provided for @callFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the phone dialler.'**
  String get callFailed;

  /// No description provided for @voiceMessageButton.
  ///
  /// In en, this message translates to:
  /// **'Record a voice message'**
  String get voiceMessageButton;

  /// No description provided for @dictateButton.
  ///
  /// In en, this message translates to:
  /// **'Speak to type'**
  String get dictateButton;

  /// No description provided for @recordingVoiceHint.
  ///
  /// In en, this message translates to:
  /// **'Recording. Tap send when you finish.'**
  String get recordingVoiceHint;

  /// No description provided for @holdToTalk.
  ///
  /// In en, this message translates to:
  /// **'Hold to talk'**
  String get holdToTalk;

  /// No description provided for @holdToTalkHint.
  ///
  /// In en, this message translates to:
  /// **'Hold down and speak. Let go to send. Slide left to cancel, or right to turn it into text.'**
  String get holdToTalkHint;

  /// No description provided for @releaseToSend.
  ///
  /// In en, this message translates to:
  /// **'Release to send'**
  String get releaseToSend;

  /// No description provided for @releaseToCancel.
  ///
  /// In en, this message translates to:
  /// **'Release to cancel'**
  String get releaseToCancel;

  /// No description provided for @releaseToConvert.
  ///
  /// In en, this message translates to:
  /// **'Release to convert to text'**
  String get releaseToConvert;

  /// No description provided for @convertToText.
  ///
  /// In en, this message translates to:
  /// **'Convert to text'**
  String get convertToText;

  /// No description provided for @convertingVoice.
  ///
  /// In en, this message translates to:
  /// **'Turning your voice into text…'**
  String get convertingVoice;

  /// No description provided for @convertFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t turn it into text.'**
  String get convertFailed;

  /// No description provided for @convertNothingHeard.
  ///
  /// In en, this message translates to:
  /// **'No words were heard. Please try again.'**
  String get convertNothingHeard;

  /// No description provided for @sendAsVoice.
  ///
  /// In en, this message translates to:
  /// **'Send as voice'**
  String get sendAsVoice;

  /// No description provided for @holdLonger.
  ///
  /// In en, this message translates to:
  /// **'Hold the button down while you speak.'**
  String get holdLonger;

  /// No description provided for @switchToVoice.
  ///
  /// In en, this message translates to:
  /// **'Switch to hold to talk'**
  String get switchToVoice;

  /// No description provided for @switchToKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Switch to keyboard'**
  String get switchToKeyboard;

  /// No description provided for @deleteRecordingButton.
  ///
  /// In en, this message translates to:
  /// **'Delete recording'**
  String get deleteRecordingButton;

  /// No description provided for @sendVoiceMessageButton.
  ///
  /// In en, this message translates to:
  /// **'Send voice message'**
  String get sendVoiceMessageButton;

  /// No description provided for @micPermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow microphone access to record voice messages.'**
  String get micPermissionNeeded;

  /// No description provided for @recordingFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not record. Please try again.'**
  String get recordingFailed;

  /// No description provided for @voicePreview.
  ///
  /// In en, this message translates to:
  /// **'🎤 Voice message ({duration})'**
  String voicePreview(String duration);

  /// No description provided for @voiceSpoken.
  ///
  /// In en, this message translates to:
  /// **'A voice message of {seconds} seconds'**
  String voiceSpoken(String seconds);

  /// No description provided for @playVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Play voice message'**
  String get playVoiceMessage;

  /// No description provided for @pauseVoiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Pause voice message'**
  String get pauseVoiceMessage;

  /// No description provided for @voicePlayFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not play this voice message.'**
  String get voicePlayFailed;

  /// No description provided for @messagePending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get messagePending;

  /// No description provided for @shareWellbeingSwitch.
  ///
  /// In en, this message translates to:
  /// **'Share my well-being summary with {name}'**
  String shareWellbeingSwitch(String name);

  /// No description provided for @shareWellbeingDetail.
  ///
  /// In en, this message translates to:
  /// **'Your mood from the Well-being Chat (never what you type), reminders done or missed, and when you last used the app.'**
  String get shareWellbeingDetail;

  /// No description provided for @wellbeingButton.
  ///
  /// In en, this message translates to:
  /// **'Well-being summary'**
  String get wellbeingButton;

  /// No description provided for @wellbeingTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s well-being'**
  String wellbeingTitle(String name);

  /// No description provided for @wellbeingNotShared.
  ///
  /// In en, this message translates to:
  /// **'{name} has not shared a well-being summary with you.'**
  String wellbeingNotShared(String name);

  /// No description provided for @wellbeingWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for {name}\'s phone to share the first summary.'**
  String wellbeingWaiting(String name);

  /// No description provided for @wellbeingActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get wellbeingActivityTitle;

  /// No description provided for @lastActiveAgo.
  ///
  /// In en, this message translates to:
  /// **'Last used the app {time} ago'**
  String lastActiveAgo(String time);

  /// No description provided for @lastActiveJustNow.
  ///
  /// In en, this message translates to:
  /// **'Using the app now'**
  String get lastActiveJustNow;

  /// No description provided for @lastActiveUnknown.
  ///
  /// In en, this message translates to:
  /// **'No app use recorded yet'**
  String get lastActiveUnknown;

  /// No description provided for @inactiveWarning.
  ///
  /// In en, this message translates to:
  /// **'No app use for {time}. Consider calling {name}.'**
  String inactiveWarning(String time, String name);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String durationMinutes(int count);

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String durationHours(int count);

  /// No description provided for @durationDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String durationDays(int count);

  /// No description provided for @wellbeingMoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Mood this week'**
  String get wellbeingMoodTitle;

  /// No description provided for @moodNone.
  ///
  /// In en, this message translates to:
  /// **'No well-being chats this week.'**
  String get moodNone;

  /// No description provided for @moodPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Only the mood is shared, never what {name} typed.'**
  String moodPrivacyNote(String name);

  /// No description provided for @distressWarning.
  ///
  /// In en, this message translates to:
  /// **'Distress detected {when}'**
  String distressWarning(String when);

  /// No description provided for @moodLonely.
  ///
  /// In en, this message translates to:
  /// **'Lonely'**
  String get moodLonely;

  /// No description provided for @moodSad.
  ///
  /// In en, this message translates to:
  /// **'Sad'**
  String get moodSad;

  /// No description provided for @moodWorried.
  ///
  /// In en, this message translates to:
  /// **'Worried'**
  String get moodWorried;

  /// No description provided for @moodScared.
  ///
  /// In en, this message translates to:
  /// **'Scared'**
  String get moodScared;

  /// No description provided for @moodConfused.
  ///
  /// In en, this message translates to:
  /// **'Confused'**
  String get moodConfused;

  /// No description provided for @moodTired.
  ///
  /// In en, this message translates to:
  /// **'Tired'**
  String get moodTired;

  /// No description provided for @moodHappy.
  ///
  /// In en, this message translates to:
  /// **'Happy'**
  String get moodHappy;

  /// No description provided for @moodDistressed.
  ///
  /// In en, this message translates to:
  /// **'Distressed'**
  String get moodDistressed;

  /// No description provided for @moodPhysicalEmergency.
  ///
  /// In en, this message translates to:
  /// **'Felt unwell'**
  String get moodPhysicalEmergency;

  /// No description provided for @wellbeingRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicine & reminders this week'**
  String get wellbeingRemindersTitle;

  /// No description provided for @remindersDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get remindersDone;

  /// No description provided for @remindersMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get remindersMissed;

  /// No description provided for @remindersSnoozed.
  ///
  /// In en, this message translates to:
  /// **'Snoozed'**
  String get remindersSnoozed;

  /// No description provided for @remindersNone.
  ///
  /// In en, this message translates to:
  /// **'No reminders were due this week.'**
  String get remindersNone;

  /// No description provided for @missedAt.
  ///
  /// In en, this message translates to:
  /// **'Missed: {title}, {when}'**
  String missedAt(String title, String when);

  /// No description provided for @wellbeingSafetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Safety this week'**
  String get wellbeingSafetyTitle;

  /// No description provided for @safetySos.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get safetySos;

  /// No description provided for @safetyFalls.
  ///
  /// In en, this message translates to:
  /// **'Possible falls'**
  String get safetyFalls;

  /// No description provided for @safetyZoneExits.
  ///
  /// In en, this message translates to:
  /// **'Left Safe Zone'**
  String get safetyZoneExits;

  /// No description provided for @wellbeingUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {when}'**
  String wellbeingUpdated(String when);

  /// No description provided for @linkRequestCallHint.
  ///
  /// In en, this message translates to:
  /// **'{name} will be able to call you on {phone}.'**
  String linkRequestCallHint(String name, String phone);

  /// No description provided for @confirmCall.
  ///
  /// In en, this message translates to:
  /// **'Call {name}?'**
  String confirmCall(String name);

  /// No description provided for @confirmCallSomeone.
  ///
  /// In en, this message translates to:
  /// **'Call one of your contacts?'**
  String get confirmCallSomeone;

  /// No description provided for @confirmCreateReminder.
  ///
  /// In en, this message translates to:
  /// **'Create a reminder?'**
  String get confirmCreateReminder;

  /// No description provided for @confirmCreateReminderTitled.
  ///
  /// In en, this message translates to:
  /// **'Create a reminder: {title}?'**
  String confirmCreateReminderTitled(String title);

  /// No description provided for @confirmReadReminder.
  ///
  /// In en, this message translates to:
  /// **'Read your next reminder?'**
  String get confirmReadReminder;

  /// No description provided for @confirmOpenReminders.
  ///
  /// In en, this message translates to:
  /// **'Open your reminders?'**
  String get confirmOpenReminders;

  /// No description provided for @confirmOpenContacts.
  ///
  /// In en, this message translates to:
  /// **'Open your contacts?'**
  String get confirmOpenContacts;

  /// No description provided for @confirmReadContactName.
  ///
  /// In en, this message translates to:
  /// **'Read the contact\'s name aloud?'**
  String get confirmReadContactName;

  /// No description provided for @confirmEmergency.
  ///
  /// In en, this message translates to:
  /// **'Start an emergency SOS? Your emergency contacts will be alerted.'**
  String get confirmEmergency;

  /// No description provided for @confirmCheckSafeZone.
  ///
  /// In en, this message translates to:
  /// **'Check whether you are in your Safe Zone?'**
  String get confirmCheckSafeZone;

  /// No description provided for @confirmOpenSafeZone.
  ///
  /// In en, this message translates to:
  /// **'Open your Safe Zone?'**
  String get confirmOpenSafeZone;

  /// No description provided for @confirmSpeechRate.
  ///
  /// In en, this message translates to:
  /// **'Change how fast I speak?'**
  String get confirmSpeechRate;

  /// No description provided for @confirmReadMessage.
  ///
  /// In en, this message translates to:
  /// **'Read the message aloud?'**
  String get confirmReadMessage;

  /// No description provided for @confirmReadNotification.
  ///
  /// In en, this message translates to:
  /// **'Read your notification aloud?'**
  String get confirmReadNotification;

  /// No description provided for @confirmStopSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Stop speaking?'**
  String get confirmStopSpeaking;

  /// No description provided for @confirmReplay.
  ///
  /// In en, this message translates to:
  /// **'Say it again?'**
  String get confirmReplay;

  /// No description provided for @confirmScamCheck.
  ///
  /// In en, this message translates to:
  /// **'Open the scam check?'**
  String get confirmScamCheck;

  /// No description provided for @confirmProfile.
  ///
  /// In en, this message translates to:
  /// **'Open your profile settings?'**
  String get confirmProfile;

  /// No description provided for @confirmDoIt.
  ///
  /// In en, this message translates to:
  /// **'Do this now?'**
  String get confirmDoIt;

  /// No description provided for @confirmYesButton.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get confirmYesButton;

  /// No description provided for @commandCancelledInChat.
  ///
  /// In en, this message translates to:
  /// **'Okay, I did not do it.'**
  String get commandCancelledInChat;

  /// No description provided for @wakeWordSwitch.
  ///
  /// In en, this message translates to:
  /// **'Listen for \"Hi Po\"'**
  String get wakeWordSwitch;

  /// No description provided for @wakeWordDetail.
  ///
  /// In en, this message translates to:
  /// **'While this app is open, say \"Hi Po\" and then what you need. The phone listens only for these words; nothing is recorded.'**
  String get wakeWordDetail;

  /// No description provided for @wakeWordNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'\"Hi Po\" is not set up on this phone yet.'**
  String get wakeWordNotSetUp;

  /// No description provided for @wakeWordNeedsMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone to use \"Hi Po\".'**
  String get wakeWordNeedsMicrophone;

  /// No description provided for @chatToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get chatToday;

  /// No description provided for @chatYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chatYesterday;

  /// No description provided for @videoCallButton.
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get videoCallButton;

  /// No description provided for @callToVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get callToVideo;

  /// No description provided for @callToVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice only'**
  String get callToVoice;

  /// No description provided for @callOtherTurnedOnVideo.
  ///
  /// In en, this message translates to:
  /// **'{name} turned on video'**
  String callOtherTurnedOnVideo(String name);

  /// No description provided for @callOtherSwitchedToVoice.
  ///
  /// In en, this message translates to:
  /// **'{name} switched to voice'**
  String callOtherSwitchedToVoice(String name);

  /// No description provided for @voiceCallButton.
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get voiceCallButton;

  /// No description provided for @callCalling.
  ///
  /// In en, this message translates to:
  /// **'Calling…'**
  String get callCalling;

  /// No description provided for @callRinging.
  ///
  /// In en, this message translates to:
  /// **'Ringing…'**
  String get callRinging;

  /// No description provided for @callIncomingVoice.
  ///
  /// In en, this message translates to:
  /// **'Incoming voice call'**
  String get callIncomingVoice;

  /// No description provided for @callIncomingVideo.
  ///
  /// In en, this message translates to:
  /// **'Incoming video call'**
  String get callIncomingVideo;

  /// No description provided for @callConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get callConnecting;

  /// No description provided for @callEnded.
  ///
  /// In en, this message translates to:
  /// **'Call ended'**
  String get callEnded;

  /// No description provided for @callDeclined.
  ///
  /// In en, this message translates to:
  /// **'Call declined'**
  String get callDeclined;

  /// No description provided for @callNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get callNoAnswer;

  /// No description provided for @callMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed call'**
  String get callMissed;

  /// No description provided for @callConnectFailed.
  ///
  /// In en, this message translates to:
  /// **'The call could not connect. Check the internet and try again.'**
  String get callConnectFailed;

  /// No description provided for @callBusy.
  ///
  /// In en, this message translates to:
  /// **'You are already on a call.'**
  String get callBusy;

  /// No description provided for @callPermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone (and the camera for video calls) to make calls.'**
  String get callPermissionNeeded;

  /// No description provided for @callAccept.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get callAccept;

  /// No description provided for @callDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get callDecline;

  /// No description provided for @callEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get callEnd;

  /// No description provided for @callMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get callMute;

  /// No description provided for @callUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get callUnmute;

  /// No description provided for @callSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get callSpeaker;

  /// No description provided for @callCameraOff.
  ///
  /// In en, this message translates to:
  /// **'Camera off'**
  String get callCameraOff;

  /// No description provided for @callCameraOn.
  ///
  /// In en, this message translates to:
  /// **'Camera on'**
  String get callCameraOn;

  /// No description provided for @callSwitchCamera.
  ///
  /// In en, this message translates to:
  /// **'Flip camera'**
  String get callSwitchCamera;

  /// No description provided for @callLogVoiceOut.
  ///
  /// In en, this message translates to:
  /// **'Outgoing voice call'**
  String get callLogVoiceOut;

  /// No description provided for @callLogVideoOut.
  ///
  /// In en, this message translates to:
  /// **'Outgoing video call'**
  String get callLogVideoOut;

  /// No description provided for @callLogVoiceIn.
  ///
  /// In en, this message translates to:
  /// **'Incoming voice call'**
  String get callLogVoiceIn;

  /// No description provided for @callLogVideoIn.
  ///
  /// In en, this message translates to:
  /// **'Incoming video call'**
  String get callLogVideoIn;

  /// No description provided for @callLogVoiceMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed voice call'**
  String get callLogVoiceMissed;

  /// No description provided for @callLogVideoMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed video call'**
  String get callLogVideoMissed;

  /// No description provided for @callLogNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get callLogNoAnswer;

  /// No description provided for @callBackHint.
  ///
  /// In en, this message translates to:
  /// **'Call back'**
  String get callBackHint;

  /// No description provided for @permissionCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get permissionCamera;

  /// No description provided for @confirmWakeWordOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on \"Hi Po\"?'**
  String get confirmWakeWordOn;

  /// No description provided for @confirmWakeWordOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off \"Hi Po\"?'**
  String get confirmWakeWordOff;

  /// No description provided for @wakeWordTurnedOn.
  ///
  /// In en, this message translates to:
  /// **'\"Hi Po\" is on. While this app is open, say \"Hi Po\" and then what you need.'**
  String get wakeWordTurnedOn;

  /// No description provided for @wakeWordTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'\"Hi Po\" is off. You can turn it on again here or in Profile.'**
  String get wakeWordTurnedOff;

  /// No description provided for @chatbotQuickWakeWordOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on \"Hi Po\"'**
  String get chatbotQuickWakeWordOn;

  /// No description provided for @chatbotQuickWakeWordOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off \"Hi Po\"'**
  String get chatbotQuickWakeWordOff;

  /// No description provided for @alertMapNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Where {name} is now'**
  String alertMapNowTitle(String name);

  /// No description provided for @liveLocationUpdated.
  ///
  /// In en, this message translates to:
  /// **'Live location, updated {time} ago'**
  String liveLocationUpdated(String time);

  /// No description provided for @liveLocationBackInside.
  ///
  /// In en, this message translates to:
  /// **'Back inside the Safe Zone'**
  String get liveLocationBackInside;

  /// No description provided for @alertMapLegendNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get alertMapLegendNow;

  /// No description provided for @alertMapLegendLeftHere.
  ///
  /// In en, this message translates to:
  /// **'Left the zone here'**
  String get alertMapLegendLeftHere;

  /// No description provided for @phoneCountryTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the country'**
  String get phoneCountryTitle;

  /// No description provided for @phoneCountryButton.
  ///
  /// In en, this message translates to:
  /// **'Country: {name}, plus {code}. Tap to change.'**
  String phoneCountryButton(String name, String code);

  /// No description provided for @verifyEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get verifyEmailTitle;

  /// No description provided for @verifyEmailBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a link to {email}. Open your email (for example Gmail), tap the link, then come back here.'**
  String verifyEmailBody(String email);

  /// No description provided for @verifyEmailSpamHint.
  ///
  /// In en, this message translates to:
  /// **'No email? Check the Spam or Promotions folder.'**
  String get verifyEmailSpamHint;

  /// No description provided for @verifyEmailDone.
  ///
  /// In en, this message translates to:
  /// **'I\'ve verified'**
  String get verifyEmailDone;

  /// No description provided for @verifyEmailResend.
  ///
  /// In en, this message translates to:
  /// **'Resend email'**
  String get verifyEmailResend;

  /// No description provided for @verifyEmailResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend email ({seconds} s)'**
  String verifyEmailResendIn(int seconds);

  /// No description provided for @verifyEmailOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'Use a different account'**
  String get verifyEmailOtherAccount;

  /// No description provided for @verifyEmailNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not verified yet. Please tap the link in the email first.'**
  String get verifyEmailNotYet;

  /// No description provided for @verifyEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Email sent again.'**
  String get verifyEmailSent;

  /// No description provided for @verifyEmailSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the email. Please try again later.'**
  String get verifyEmailSendFailed;

  /// No description provided for @scamChatSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Check a chat'**
  String get scamChatSectionTitle;

  /// No description provided for @scamChatSectionHint.
  ///
  /// In en, this message translates to:
  /// **'Choose who you are chatting with. The app reads their recent messages together and tells you the chance it is a scam.'**
  String get scamChatSectionHint;

  /// No description provided for @scamNoChats.
  ///
  /// In en, this message translates to:
  /// **'You have no chats yet. Link a family member or caregiver first.'**
  String get scamNoChats;

  /// No description provided for @scamNoMessagesYet.
  ///
  /// In en, this message translates to:
  /// **'No messages received yet'**
  String get scamNoMessagesYet;

  /// No description provided for @scamWatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatic scam watch'**
  String get scamWatchTitle;

  /// No description provided for @scamWatchHint.
  ///
  /// In en, this message translates to:
  /// **'Checks every new chat message for you and warns you straight away.'**
  String get scamWatchHint;

  /// No description provided for @scamWatchOnUntil.
  ///
  /// In en, this message translates to:
  /// **'On until {time}'**
  String scamWatchOnUntil(String time);

  /// No description provided for @scamWatchOnAlways.
  ///
  /// In en, this message translates to:
  /// **'On, always'**
  String get scamWatchOnAlways;

  /// No description provided for @scamWatchOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Choose how long to watch:'**
  String get scamWatchOff;

  /// No description provided for @scamWatchHour.
  ///
  /// In en, this message translates to:
  /// **'1 hour'**
  String get scamWatchHour;

  /// No description provided for @scamWatchDay.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get scamWatchDay;

  /// No description provided for @scamWatchWeek.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get scamWatchWeek;

  /// No description provided for @scamWatchAlways.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get scamWatchAlways;

  /// No description provided for @scamWatchStop.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get scamWatchStop;

  /// No description provided for @scamShieldOn.
  ///
  /// In en, this message translates to:
  /// **'You are protected'**
  String get scamShieldOn;

  /// No description provided for @scamShieldPartly.
  ///
  /// In en, this message translates to:
  /// **'Partly protected'**
  String get scamShieldPartly;

  /// No description provided for @scamShieldOff.
  ///
  /// In en, this message translates to:
  /// **'Protection is off'**
  String get scamShieldOff;

  /// No description provided for @scamShieldWatch.
  ///
  /// In en, this message translates to:
  /// **'Message watch'**
  String get scamShieldWatch;

  /// No description provided for @scamShieldCalls.
  ///
  /// In en, this message translates to:
  /// **'Call warnings'**
  String get scamShieldCalls;

  /// No description provided for @scamStatusOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get scamStatusOn;

  /// No description provided for @scamStatusOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get scamStatusOff;

  /// No description provided for @scamCheckChatButton.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get scamCheckChatButton;

  /// No description provided for @scamCheckThisChat.
  ///
  /// In en, this message translates to:
  /// **'Check this chat for scams'**
  String get scamCheckThisChat;

  /// No description provided for @scamVoiceConverting.
  ///
  /// In en, this message translates to:
  /// **'Turning the voice message into text to check it…'**
  String get scamVoiceConverting;

  /// No description provided for @scamVoiceFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t turn the voice message into text. Please try again.'**
  String get scamVoiceFailed;

  /// No description provided for @scamSearchChats.
  ///
  /// In en, this message translates to:
  /// **'Search a name'**
  String get scamSearchChats;

  /// No description provided for @scamShowAllChats.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} chats'**
  String scamShowAllChats(int count);

  /// No description provided for @scamShowFewerChats.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get scamShowFewerChats;

  /// No description provided for @scamNoChatMatch.
  ///
  /// In en, this message translates to:
  /// **'No one with that name.'**
  String get scamNoChatMatch;

  /// No description provided for @scamShowAllMessages.
  ///
  /// In en, this message translates to:
  /// **'Show all {count} messages'**
  String scamShowAllMessages(int count);

  /// No description provided for @scamCloseResult.
  ///
  /// In en, this message translates to:
  /// **'Close the result'**
  String get scamCloseResult;

  /// No description provided for @scamLastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last check: {level}'**
  String scamLastChecked(Object level);

  /// No description provided for @scamWatchAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Possible scam from {name}'**
  String scamWatchAlertTitle(String name);

  /// No description provided for @scamWatchAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Warnings from the scam watch'**
  String get scamWatchAlertsTitle;

  /// No description provided for @scamChance.
  ///
  /// In en, this message translates to:
  /// **'Scam chance: {percent}%'**
  String scamChance(int percent);

  /// No description provided for @scamLooksLike.
  ///
  /// In en, this message translates to:
  /// **'Looks like: {type}'**
  String scamLooksLike(String type);

  /// No description provided for @scamTypeOfficer.
  ///
  /// In en, this message translates to:
  /// **'a fake police, court or LHDN officer (\"Macau scam\")'**
  String get scamTypeOfficer;

  /// No description provided for @scamTypeBank.
  ///
  /// In en, this message translates to:
  /// **'a fake bank or e-wallet warning'**
  String get scamTypeBank;

  /// No description provided for @scamTypeParcel.
  ///
  /// In en, this message translates to:
  /// **'a parcel or delivery scam'**
  String get scamTypeParcel;

  /// No description provided for @scamTypeInvestment.
  ///
  /// In en, this message translates to:
  /// **'an investment scam'**
  String get scamTypeInvestment;

  /// No description provided for @scamTypeJob.
  ///
  /// In en, this message translates to:
  /// **'a job scam'**
  String get scamTypeJob;

  /// No description provided for @scamTypeLove.
  ///
  /// In en, this message translates to:
  /// **'a love scam'**
  String get scamTypeLove;

  /// No description provided for @scamTypePrize.
  ///
  /// In en, this message translates to:
  /// **'a prize scam'**
  String get scamTypePrize;

  /// No description provided for @scamTypeFamily.
  ///
  /// In en, this message translates to:
  /// **'a \"family emergency\" scam'**
  String get scamTypeFamily;

  /// No description provided for @scamFlaggedTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages that raised the risk:'**
  String get scamFlaggedTitle;

  /// No description provided for @scamReasonTrustThenAsk.
  ///
  /// In en, this message translates to:
  /// **'The chat started friendly, then asked for money, a code or a click.'**
  String get scamReasonTrustThenAsk;

  /// No description provided for @scamReasonRepeated.
  ///
  /// In en, this message translates to:
  /// **'Money, codes or pressure came up more than once.'**
  String get scamReasonRepeated;

  /// No description provided for @scamTipTrustThenAsk.
  ///
  /// In en, this message translates to:
  /// **'Scammers often chat kindly for days before asking for money. Call the person on a number you already know to check it is really them.'**
  String get scamTipTrustThenAsk;

  /// No description provided for @scamSemakMuleTitle.
  ///
  /// In en, this message translates to:
  /// **'Check these numbers on Semak Mule (police list of numbers used in scams):'**
  String get scamSemakMuleTitle;

  /// No description provided for @scamSemakMuleButton.
  ///
  /// In en, this message translates to:
  /// **'Copy {number} and open Semak Mule'**
  String scamSemakMuleButton(String number);

  /// No description provided for @scamSemakMuleCopied.
  ///
  /// In en, this message translates to:
  /// **'Number copied. Paste it into the Semak Mule search box.'**
  String get scamSemakMuleCopied;

  /// No description provided for @scamWebFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the web page.'**
  String get scamWebFailed;

  /// No description provided for @scamAiNotice.
  ///
  /// In en, this message translates to:
  /// **'Checked with Google Gemini AI: the messages you check are sent to Google for this.'**
  String get scamAiNotice;

  /// No description provided for @scamCheckedByAi.
  ///
  /// In en, this message translates to:
  /// **'Checked by Gemini AI'**
  String get scamCheckedByAi;

  /// No description provided for @scamCheckedOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Checked on this phone'**
  String get scamCheckedOnPhone;

  /// No description provided for @scamAiReasonsTitle.
  ///
  /// In en, this message translates to:
  /// **'What the AI noticed:'**
  String get scamAiReasonsTitle;

  /// No description provided for @caregiverAlertMedication.
  ///
  /// In en, this message translates to:
  /// **'{name} has not taken their medicine: {medicine}'**
  String caregiverAlertMedication(String name, String medicine);

  /// No description provided for @caregiverAlertNoCheckIn.
  ///
  /// In en, this message translates to:
  /// **'{name} has not checked in today (by {time})'**
  String caregiverAlertNoCheckIn(String name, String time);

  /// No description provided for @checkInTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily check-in'**
  String get checkInTitle;

  /// No description provided for @checkInHint.
  ///
  /// In en, this message translates to:
  /// **'Tap once a day, by {time}, so your family knows you are well.'**
  String checkInHint(String time);

  /// No description provided for @checkInButton.
  ///
  /// In en, this message translates to:
  /// **'I\'m OK today'**
  String get checkInButton;

  /// No description provided for @checkInDone.
  ///
  /// In en, this message translates to:
  /// **'You checked in today at {time}. Thank you!'**
  String checkInDone(String time);

  /// No description provided for @checkInPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Good day! Are you OK?'**
  String get checkInPromptTitle;

  /// No description provided for @checkInPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Open PulseChat and tap \"I\'m OK today\" so your family knows you are well.'**
  String get checkInPromptBody;

  /// No description provided for @checkInSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily check-in'**
  String get checkInSettingsTitle;

  /// No description provided for @checkInSwitch.
  ///
  /// In en, this message translates to:
  /// **'Daily \"I\'m OK\" check-in'**
  String get checkInSwitch;

  /// No description provided for @checkInSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'If you do not check in or open the app by the time below, the app asks if you are OK, then tells your caregivers.'**
  String get checkInSwitchHint;

  /// No description provided for @checkInTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Check in by'**
  String get checkInTimeLabel;

  /// No description provided for @checkInDoneAt.
  ///
  /// In en, this message translates to:
  /// **'Checked in today at {time}'**
  String checkInDoneAt(String time);

  /// No description provided for @checkInNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not checked in yet today (by {time})'**
  String checkInNotYet(String time);

  /// No description provided for @checkInLate.
  ///
  /// In en, this message translates to:
  /// **'Has not checked in today (was due by {time})'**
  String checkInLate(String time);

  /// No description provided for @alertMapLegendHelpHere.
  ///
  /// In en, this message translates to:
  /// **'Asked for help here'**
  String get alertMapLegendHelpHere;

  /// No description provided for @liveLocationSosEnded.
  ///
  /// In en, this message translates to:
  /// **'They said they are safe: sharing has stopped'**
  String get liveLocationSosEnded;

  /// No description provided for @escalationTitle.
  ///
  /// In en, this message translates to:
  /// **'No one has answered yet'**
  String get escalationTitle;

  /// No description provided for @escalationCall999Button.
  ///
  /// In en, this message translates to:
  /// **'Call 999 (police and ambulance)'**
  String get escalationCall999Button;

  /// No description provided for @escalationCallContactSpoken.
  ///
  /// In en, this message translates to:
  /// **'No caregiver has answered yet. Please call {name} now.'**
  String escalationCallContactSpoken(String name);

  /// No description provided for @escalationCall999Spoken.
  ///
  /// In en, this message translates to:
  /// **'Still no answer. If you need urgent help, call 999 now.'**
  String get escalationCall999Spoken;

  /// No description provided for @caregiverAlertRepeatBody.
  ///
  /// In en, this message translates to:
  /// **'Still not acknowledged. Please check on them now.'**
  String get caregiverAlertRepeatBody;

  /// No description provided for @medicalCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Medical card'**
  String get medicalCardTitle;

  /// No description provided for @medicalSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Blood type, allergies, illnesses and medicines, for paramedics'**
  String get medicalSettingsHint;

  /// No description provided for @medicalEditButton.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get medicalEditButton;

  /// No description provided for @medicalEmpty.
  ///
  /// In en, this message translates to:
  /// **'No medical information yet. Add it so paramedics know about your allergies and medicines in an emergency.'**
  String get medicalEmpty;

  /// No description provided for @medicalBloodType.
  ///
  /// In en, this message translates to:
  /// **'Blood type'**
  String get medicalBloodType;

  /// No description provided for @medicalAllergies.
  ///
  /// In en, this message translates to:
  /// **'Allergies'**
  String get medicalAllergies;

  /// No description provided for @medicalConditions.
  ///
  /// In en, this message translates to:
  /// **'Illnesses and conditions'**
  String get medicalConditions;

  /// No description provided for @medicalMedicines.
  ///
  /// In en, this message translates to:
  /// **'Medicines'**
  String get medicalMedicines;

  /// No description provided for @medicalNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes for paramedics'**
  String get medicalNotes;

  /// No description provided for @medicalNotGiven.
  ///
  /// In en, this message translates to:
  /// **'Not given'**
  String get medicalNotGiven;

  /// No description provided for @medicalNotKnown.
  ///
  /// In en, this message translates to:
  /// **'Not known'**
  String get medicalNotKnown;

  /// No description provided for @medicalEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit medical card'**
  String get medicalEditTitle;

  /// No description provided for @medicalEditIntro.
  ///
  /// In en, this message translates to:
  /// **'Shown to paramedics from the SOS screen, and on the lock screen during an emergency. Kept on this phone.'**
  String get medicalEditIntro;

  /// No description provided for @medicalAllergiesHint.
  ///
  /// In en, this message translates to:
  /// **'For example: penicillin, seafood'**
  String get medicalAllergiesHint;

  /// No description provided for @medicalConditionsHint.
  ///
  /// In en, this message translates to:
  /// **'For example: diabetes, high blood pressure'**
  String get medicalConditionsHint;

  /// No description provided for @medicalMedicinesHint.
  ///
  /// In en, this message translates to:
  /// **'For example: Amlodipine 5 mg every morning'**
  String get medicalMedicinesHint;

  /// No description provided for @medicalNotesHint.
  ///
  /// In en, this message translates to:
  /// **'For example: uses a pacemaker'**
  String get medicalNotesHint;

  /// No description provided for @medicalUseReminders.
  ///
  /// In en, this message translates to:
  /// **'Use my medicine reminders: {list}'**
  String medicalUseReminders(String list);

  /// No description provided for @medicalSaved.
  ///
  /// In en, this message translates to:
  /// **'Medical card saved.'**
  String get medicalSaved;

  /// No description provided for @medicalBloodTypeLine.
  ///
  /// In en, this message translates to:
  /// **'Blood type: {type}'**
  String medicalBloodTypeLine(String type);

  /// No description provided for @medicalAllergiesLine.
  ///
  /// In en, this message translates to:
  /// **'Allergies: {text}'**
  String medicalAllergiesLine(String text);

  /// No description provided for @medicalConditionsLine.
  ///
  /// In en, this message translates to:
  /// **'Conditions: {text}'**
  String medicalConditionsLine(String text);

  /// No description provided for @medicalMedicinesLine.
  ///
  /// In en, this message translates to:
  /// **'Medicines: {text}'**
  String medicalMedicinesLine(String text);

  /// No description provided for @medicalContactLine.
  ///
  /// In en, this message translates to:
  /// **'Emergency contact: {name} {phone}'**
  String medicalContactLine(String name, String phone);

  /// No description provided for @medicalLockScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'SOS: medical information'**
  String get medicalLockScreenTitle;

  /// No description provided for @medicalShowButton.
  ///
  /// In en, this message translates to:
  /// **'Show my medical card'**
  String get medicalShowButton;

  /// No description provided for @scamCallTitle.
  ///
  /// In en, this message translates to:
  /// **'Scam call warnings'**
  String get scamCallTitle;

  /// No description provided for @scamCallHint.
  ///
  /// In en, this message translates to:
  /// **'While your phone rings, PulseChat warns you about hidden, overseas and unknown numbers, and numbers you blocked. Calls are never blocked.'**
  String get scamCallHint;

  /// No description provided for @scamCallSwitch.
  ///
  /// In en, this message translates to:
  /// **'Warn me about possible scam calls'**
  String get scamCallSwitch;

  /// No description provided for @scamCallRefused.
  ///
  /// In en, this message translates to:
  /// **'PulseChat was not allowed to check calls. Turn the switch on again and choose PulseChat when Android asks.'**
  String get scamCallRefused;

  /// No description provided for @scamCallRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Calls you were warned about'**
  String get scamCallRecentTitle;

  /// No description provided for @scamCallKindBlocked.
  ///
  /// In en, this message translates to:
  /// **'A number you blocked'**
  String get scamCallKindBlocked;

  /// No description provided for @scamCallKindHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden number'**
  String get scamCallKindHidden;

  /// No description provided for @scamCallKindOverseas.
  ///
  /// In en, this message translates to:
  /// **'Overseas number'**
  String get scamCallKindOverseas;

  /// No description provided for @scamCallKindUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not in your contacts'**
  String get scamCallKindUnknown;

  /// No description provided for @scamCallClear.
  ///
  /// In en, this message translates to:
  /// **'Clear list'**
  String get scamCallClear;

  /// No description provided for @scamCallBlocked.
  ///
  /// In en, this message translates to:
  /// **'Warning: a number you blocked is calling'**
  String get scamCallBlocked;

  /// No description provided for @scamCallHidden.
  ///
  /// In en, this message translates to:
  /// **'Possible scam call: hidden number'**
  String get scamCallHidden;

  /// No description provided for @scamCallOverseas.
  ///
  /// In en, this message translates to:
  /// **'Possible scam call from overseas'**
  String get scamCallOverseas;

  /// No description provided for @scamCallUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown caller: be careful'**
  String get scamCallUnknown;

  /// No description provided for @scamCallBody.
  ///
  /// In en, this message translates to:
  /// **'Never share your OTP, PIN, password or bank details. If they say they are the police or your bank, hang up and call the official number yourself.'**
  String get scamCallBody;

  /// No description provided for @sosSmsButton.
  ///
  /// In en, this message translates to:
  /// **'Send SOS by SMS'**
  String get sosSmsButton;

  /// No description provided for @sosSmsText.
  ///
  /// In en, this message translates to:
  /// **'SOS from {name} (PulseChat): I need help.'**
  String sosSmsText(String name);

  /// No description provided for @sosSmsSomeone.
  ///
  /// In en, this message translates to:
  /// **'your family member'**
  String get sosSmsSomeone;

  /// No description provided for @sosSmsLocation.
  ///
  /// In en, this message translates to:
  /// **'My location: {link}'**
  String sosSmsLocation(String link);

  /// No description provided for @sosSmsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the SMS app.'**
  String get sosSmsFailed;

  /// No description provided for @caregiverAlertLowMedicine.
  ///
  /// In en, this message translates to:
  /// **'{name} is running low on medicine: {medicine}'**
  String caregiverAlertLowMedicine(String name, String medicine);

  /// No description provided for @medicineTrackButton.
  ///
  /// In en, this message translates to:
  /// **'Track tablets left (for refills)'**
  String get medicineTrackButton;

  /// No description provided for @medicineLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String medicineLeft(int count);

  /// No description provided for @medicineDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'about {days} days'**
  String medicineDaysLeft(int days);

  /// No description provided for @medicineRefillSoon.
  ///
  /// In en, this message translates to:
  /// **'refill soon'**
  String get medicineRefillSoon;

  /// No description provided for @medicineStockTitle.
  ///
  /// In en, this message translates to:
  /// **'Tablets left: {medicine}'**
  String medicineStockTitle(String medicine);

  /// No description provided for @medicineLeftLabel.
  ///
  /// In en, this message translates to:
  /// **'Tablets left now'**
  String get medicineLeftLabel;

  /// No description provided for @medicinePerDoseLabel.
  ///
  /// In en, this message translates to:
  /// **'Tablets each time'**
  String get medicinePerDoseLabel;

  /// No description provided for @medicineStopTracking.
  ///
  /// In en, this message translates to:
  /// **'Stop counting'**
  String get medicineStopTracking;

  /// No description provided for @medicineLowTitle.
  ///
  /// In en, this message translates to:
  /// **'Running low: {medicine}'**
  String medicineLowTitle(String medicine);

  /// No description provided for @medicineLowBodyDays.
  ///
  /// In en, this message translates to:
  /// **'About {days} days left. Ask your doctor or pharmacy for a refill.'**
  String medicineLowBodyDays(int days);

  /// No description provided for @medicineLowBodyDoses.
  ///
  /// In en, this message translates to:
  /// **'{count} left. Ask your doctor or pharmacy for a refill.'**
  String medicineLowBodyDoses(int count);

  /// No description provided for @checkRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} asks: Are you OK?'**
  String checkRequestTitle(String name);

  /// No description provided for @checkRequestBody.
  ///
  /// In en, this message translates to:
  /// **'Open PulseChat and answer with one tap.'**
  String get checkRequestBody;

  /// No description provided for @checkRequestSpoken.
  ///
  /// In en, this message translates to:
  /// **'{name} is asking if you are OK. Tap I am OK, or I need help.'**
  String checkRequestSpoken(String name);

  /// No description provided for @checkAnswerOk.
  ///
  /// In en, this message translates to:
  /// **'I\'m OK'**
  String get checkAnswerOk;

  /// No description provided for @checkAnswerHelp.
  ///
  /// In en, this message translates to:
  /// **'I need help'**
  String get checkAnswerHelp;

  /// No description provided for @checkAskButton.
  ///
  /// In en, this message translates to:
  /// **'Ask: Are you OK?'**
  String get checkAskButton;

  /// No description provided for @checkAskSent.
  ///
  /// In en, this message translates to:
  /// **'Asked {name}. Their answer will show here.'**
  String checkAskSent(String name);

  /// No description provided for @checkWaiting.
  ///
  /// In en, this message translates to:
  /// **'Asked at {time}, waiting for an answer'**
  String checkWaiting(String time);

  /// No description provided for @checkAnsweredOk.
  ///
  /// In en, this message translates to:
  /// **'{name} said they are OK ({time})'**
  String checkAnsweredOk(String name, String time);

  /// No description provided for @checkAnsweredHelp.
  ///
  /// In en, this message translates to:
  /// **'{name} said they need help: an SOS has been sent'**
  String checkAnsweredHelp(String name);

  /// No description provided for @healthTitle.
  ///
  /// In en, this message translates to:
  /// **'My health readings'**
  String get healthTitle;

  /// No description provided for @healthSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Blood pressure, blood sugar, heart rate and weight'**
  String get healthSettingsHint;

  /// No description provided for @healthIntro.
  ///
  /// In en, this message translates to:
  /// **'Write down your readings here. Your doctor and, if you share your well-being, your family can see how they change.'**
  String get healthIntro;

  /// No description provided for @healthBloodPressure.
  ///
  /// In en, this message translates to:
  /// **'Blood pressure'**
  String get healthBloodPressure;

  /// No description provided for @healthBloodSugar.
  ///
  /// In en, this message translates to:
  /// **'Blood sugar'**
  String get healthBloodSugar;

  /// No description provided for @healthHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart rate'**
  String get healthHeartRate;

  /// No description provided for @healthWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get healthWeight;

  /// No description provided for @healthAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get healthAddButton;

  /// No description provided for @healthNone.
  ///
  /// In en, this message translates to:
  /// **'No readings yet'**
  String get healthNone;

  /// No description provided for @healthSystolic.
  ///
  /// In en, this message translates to:
  /// **'Top number (systolic)'**
  String get healthSystolic;

  /// No description provided for @healthDiastolic.
  ///
  /// In en, this message translates to:
  /// **'Bottom number (diastolic)'**
  String get healthDiastolic;

  /// No description provided for @healthSaved.
  ///
  /// In en, this message translates to:
  /// **'Reading saved.'**
  String get healthSaved;

  /// No description provided for @healthFlagLow.
  ///
  /// In en, this message translates to:
  /// **'Lower than usual. Rest and measure again; call your doctor if you feel unwell.'**
  String get healthFlagLow;

  /// No description provided for @healthFlagHigh.
  ///
  /// In en, this message translates to:
  /// **'Higher than usual. Rest and measure again; tell your doctor.'**
  String get healthFlagHigh;

  /// No description provided for @healthFlagUrgent.
  ///
  /// In en, this message translates to:
  /// **'Very high or very low. If you feel unwell, call your doctor or 999 now.'**
  String get healthFlagUrgent;

  /// No description provided for @reportButton.
  ///
  /// In en, this message translates to:
  /// **'Weekly report (PDF)'**
  String get reportButton;

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Weekly report: {name}'**
  String reportTitle(String name);

  /// No description provided for @reportPeriod.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String reportPeriod(String from, String to);

  /// No description provided for @reportFooter.
  ///
  /// In en, this message translates to:
  /// **'Made with PulseChat on {date}. A summary to discuss with a doctor; not a medical record.'**
  String reportFooter(String date);

  /// No description provided for @reportReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders and medicines'**
  String get reportReminders;

  /// No description provided for @reportReminderCounts.
  ///
  /// In en, this message translates to:
  /// **'Done: {done} · Snoozed: {snoozed} · Missed: {missed}'**
  String reportReminderCounts(int done, int snoozed, int missed);

  /// No description provided for @reportMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed: {title} ({when})'**
  String reportMissed(String title, String when);

  /// No description provided for @reportCheckInOff.
  ///
  /// In en, this message translates to:
  /// **'Daily check-in is off.'**
  String get reportCheckInOff;

  /// No description provided for @reportLastCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Last check-in: {when}'**
  String reportLastCheckIn(String when);

  /// No description provided for @reportNoCheckIn.
  ///
  /// In en, this message translates to:
  /// **'No check-in recorded.'**
  String get reportNoCheckIn;

  /// No description provided for @reportMood.
  ///
  /// In en, this message translates to:
  /// **'Mood (from the well-being chat)'**
  String get reportMood;

  /// No description provided for @reportNoMood.
  ///
  /// In en, this message translates to:
  /// **'No mood recorded this week.'**
  String get reportNoMood;

  /// No description provided for @reportAlerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts this week'**
  String get reportAlerts;

  /// No description provided for @reportNoAlerts.
  ///
  /// In en, this message translates to:
  /// **'No alerts this week.'**
  String get reportNoAlerts;

  /// No description provided for @zoneScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'When to watch'**
  String get zoneScheduleTitle;

  /// No description provided for @zoneScheduleAlways.
  ///
  /// In en, this message translates to:
  /// **'All the time'**
  String get zoneScheduleAlways;

  /// No description provided for @zoneScheduleBetween.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}, {days}'**
  String zoneScheduleBetween(String from, String to, String days);

  /// No description provided for @zoneEveryDay.
  ///
  /// In en, this message translates to:
  /// **'every day'**
  String get zoneEveryDay;

  /// No description provided for @zoneFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get zoneFrom;

  /// No description provided for @zoneTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get zoneTo;

  /// No description provided for @zoneDaysHint.
  ///
  /// In en, this message translates to:
  /// **'On these days (none chosen: every day):'**
  String get zoneDaysHint;

  /// No description provided for @zonePausedNow.
  ///
  /// In en, this message translates to:
  /// **'Not watching now: outside the chosen times.'**
  String get zonePausedNow;

  /// No description provided for @privacyNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice'**
  String get privacyNoticeTitle;

  /// No description provided for @privacyIntro.
  ///
  /// In en, this message translates to:
  /// **'PulseChat keeps some of your personal information so it can keep you safe and in touch. Here is what, why, and your rights under the Personal Data Protection Act 2010.'**
  String get privacyIntro;

  /// No description provided for @privacyWhatTitle.
  ///
  /// In en, this message translates to:
  /// **'What is kept'**
  String get privacyWhatTitle;

  /// No description provided for @privacyWhatBody.
  ///
  /// In en, this message translates to:
  /// **'Your name, age, email and phone number; your trusted contacts; reminders and whether you took them; your Safe Zone and, during an SOS or after leaving it, your location; messages and calls with linked family; well-being chat moods (not what you typed), check-ins, health readings and your medical card; scam checks; and app settings.'**
  String get privacyWhatBody;

  /// No description provided for @privacyWhoTitle.
  ///
  /// In en, this message translates to:
  /// **'Who can see it'**
  String get privacyWhoTitle;

  /// No description provided for @privacyWhoBody.
  ///
  /// In en, this message translates to:
  /// **'Only you and the family or caregivers you link and approve. You choose what they get: SOS and Safe Zone alerts, and your well-being summary only if you switch it on. Scam checks, and what you say to the AI Assistant (with your contacts\' names and reminder titles), may be sent to Google Gemini to understand them; you can switch the assistant\'s use off in Settings. Nothing is sold or used for advertising.'**
  String get privacyWhoBody;

  /// No description provided for @privacyWhereTitle.
  ///
  /// In en, this message translates to:
  /// **'Where it is kept'**
  String get privacyWhereTitle;

  /// No description provided for @privacyWhereBody.
  ///
  /// In en, this message translates to:
  /// **'On this phone, and in Google Firebase (Malaysia region, asia-southeast1) so your family can receive alerts and your data is kept when you change phone. Your medical card, health readings and check-ins stay on this phone (readings are shared only in your well-being summary).'**
  String get privacyWhereBody;

  /// No description provided for @privacyRightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your rights'**
  String get privacyRightsTitle;

  /// No description provided for @privacyRightsBody.
  ///
  /// In en, this message translates to:
  /// **'You can see and correct your information in the app, turn sharing off at any time, unlink a caregiver, and delete your account and data in Settings → Delete my account and data. Messages you already sent stay with the person you sent them to.'**
  String get privacyRightsBody;

  /// No description provided for @privacyAgreeButton.
  ///
  /// In en, this message translates to:
  /// **'I agree'**
  String get privacyAgreeButton;

  /// No description provided for @privacyDisagreeButton.
  ///
  /// In en, this message translates to:
  /// **'I do not agree: sign out'**
  String get privacyDisagreeButton;

  /// No description provided for @privacyAgreeCheckbox.
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the privacy notice'**
  String get privacyAgreeCheckbox;

  /// No description provided for @privacyAgreeRequired.
  ///
  /// In en, this message translates to:
  /// **'Please agree to the privacy notice to create an account.'**
  String get privacyAgreeRequired;

  /// No description provided for @privacyReadButton.
  ///
  /// In en, this message translates to:
  /// **'Read the privacy notice'**
  String get privacyReadButton;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete my account and data'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountIntro.
  ///
  /// In en, this message translates to:
  /// **'This deletes your account, your contacts, reminders, Safe Zone, health readings, medical card, scam checks, alerts and settings, from this phone and from the cloud. Your caregiver links end. This cannot be undone.'**
  String get deleteAccountIntro;

  /// No description provided for @deleteAccountKept.
  ///
  /// In en, this message translates to:
  /// **'Messages you already sent stay in the other person\'s chat.'**
  String get deleteAccountKept;

  /// No description provided for @deleteAccountButton.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get deleteAccountButton;

  /// No description provided for @deleteAccountConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountConfirmTitle;

  /// No description provided for @deleteAccountConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Everything listed will be deleted and cannot be brought back.'**
  String get deleteAccountConfirmBody;

  /// No description provided for @deleteAccountDone.
  ///
  /// In en, this message translates to:
  /// **'Your account and data have been deleted.'**
  String get deleteAccountDone;

  /// No description provided for @caregiverAlertLowBattery.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s phone battery is low ({level})'**
  String caregiverAlertLowBattery(String name, String level);

  /// No description provided for @caregiverAlertNoMovement.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s phone has not moved for {hours} hours'**
  String caregiverAlertNoMovement(String name, String hours);

  /// No description provided for @lowBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery low: {level}%'**
  String lowBatteryTitle(int level);

  /// No description provided for @lowBatteryBody.
  ///
  /// In en, this message translates to:
  /// **'Please charge your phone so SOS and your safety alerts keep working.'**
  String get lowBatteryBody;

  /// No description provided for @phoneWatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone checks'**
  String get phoneWatchTitle;

  /// No description provided for @lowBatterySwitch.
  ///
  /// In en, this message translates to:
  /// **'Tell my caregivers when my battery is low'**
  String get lowBatterySwitch;

  /// No description provided for @lowBatterySwitchHint.
  ///
  /// In en, this message translates to:
  /// **'At 15%, so SOS and the safety alerts keep working.'**
  String get lowBatterySwitchHint;

  /// No description provided for @noMovementSwitch.
  ///
  /// In en, this message translates to:
  /// **'Tell my caregivers if my phone does not move for 6 hours'**
  String get noMovementSwitch;

  /// No description provided for @noMovementSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Between 8:00 and 21:00. Only useful if you keep the phone with you.'**
  String get noMovementSwitchHint;

  /// No description provided for @backupCaregiverSwitch.
  ///
  /// In en, this message translates to:
  /// **'Backup caregiver'**
  String get backupCaregiverSwitch;

  /// No description provided for @backupCaregiverDetail.
  ///
  /// In en, this message translates to:
  /// **'Only alerted if nobody answers an SOS or fall within 3 minutes.'**
  String get backupCaregiverDetail;

  /// No description provided for @backupCaregiverNote.
  ///
  /// In en, this message translates to:
  /// **'You are a backup caregiver: you are alerted if nobody else answers within 3 minutes.'**
  String get backupCaregiverNote;

  /// No description provided for @otherPlacesTitle.
  ///
  /// In en, this message translates to:
  /// **'Other safe places'**
  String get otherPlacesTitle;

  /// No description provided for @otherPlacesHint.
  ///
  /// In en, this message translates to:
  /// **'Like your daughter\'s home or the clinic. You are safe in any of them; caregivers are alerted only after you leave them all.'**
  String get otherPlacesHint;

  /// No description provided for @addPlaceHereButton.
  ///
  /// In en, this message translates to:
  /// **'Add the place where I am now'**
  String get addPlaceHereButton;

  /// No description provided for @placeNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name of this place'**
  String get placeNameLabel;

  /// No description provided for @removePlaceTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String removePlaceTooltip(Object name);

  /// No description provided for @placeAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added as a safe place'**
  String placeAdded(Object name);

  /// No description provided for @placeAddFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not find where you are clearly enough. Try again near a window or outside.'**
  String get placeAddFailed;

  /// No description provided for @briefingGreeting.
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}.'**
  String briefingGreeting(Object name);

  /// No description provided for @briefingGreetingNoName.
  ///
  /// In en, this message translates to:
  /// **'Good morning.'**
  String get briefingGreetingNoName;

  /// No description provided for @briefingDate.
  ///
  /// In en, this message translates to:
  /// **'Today is {date}.'**
  String briefingDate(Object date);

  /// No description provided for @briefingItem.
  ///
  /// In en, this message translates to:
  /// **'{title} at {time}'**
  String briefingItem(String title, String time);

  /// No description provided for @briefingMedicines.
  ///
  /// In en, this message translates to:
  /// **'Your medicines today: {list}.'**
  String briefingMedicines(Object list);

  /// No description provided for @briefingNoMedicine.
  ///
  /// In en, this message translates to:
  /// **'No medicines today.'**
  String get briefingNoMedicine;

  /// No description provided for @briefingAppointments.
  ///
  /// In en, this message translates to:
  /// **'Appointments: {list}.'**
  String briefingAppointments(Object list);

  /// No description provided for @briefingTasks.
  ///
  /// In en, this message translates to:
  /// **'Also today: {list}.'**
  String briefingTasks(Object list);

  /// No description provided for @briefingNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing is planned for today.'**
  String get briefingNothing;

  /// No description provided for @briefingLow.
  ///
  /// In en, this message translates to:
  /// **'Running low: {names}. Please ask for more soon.'**
  String briefingLow(Object names);

  /// No description provided for @briefingEnd.
  ///
  /// In en, this message translates to:
  /// **'Have a good day.'**
  String get briefingEnd;

  /// No description provided for @briefingCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s plan'**
  String get briefingCardTitle;

  /// No description provided for @briefingCardButton.
  ///
  /// In en, this message translates to:
  /// **'Read it to me'**
  String get briefingCardButton;

  /// No description provided for @briefingSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Morning briefing'**
  String get briefingSettingsTitle;

  /// No description provided for @briefingSwitch.
  ///
  /// In en, this message translates to:
  /// **'Read my plan each morning'**
  String get briefingSwitch;

  /// No description provided for @briefingSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'The first time you open the app before noon: the date, medicines, appointments and tasks.'**
  String get briefingSwitchHint;

  /// No description provided for @briefingReadNow.
  ///
  /// In en, this message translates to:
  /// **'Read today\'s plan now'**
  String get briefingReadNow;

  /// No description provided for @leaveLabel.
  ///
  /// In en, this message translates to:
  /// **'Remind me to leave'**
  String get leaveLabel;

  /// No description provided for @leaveOff.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get leaveOff;

  /// No description provided for @leaveNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Time to leave for {title}'**
  String leaveNowTitle(Object title);

  /// No description provided for @leaveNowBody.
  ///
  /// In en, this message translates to:
  /// **'Your appointment is at {time}. Take your IC and medicines.'**
  String leaveNowBody(Object time);

  /// No description provided for @tourStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String tourStep(int step, int total);

  /// No description provided for @tourSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tourSkip;

  /// No description provided for @tourNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tourNext;

  /// No description provided for @tourBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get tourBack;

  /// No description provided for @tourDone.
  ///
  /// In en, this message translates to:
  /// **'Start using PulseChat'**
  String get tourDone;

  /// No description provided for @tourReadAloud.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get tourReadAloud;

  /// No description provided for @tourOpen.
  ///
  /// In en, this message translates to:
  /// **'How to use PulseChat'**
  String get tourOpen;

  /// No description provided for @tourWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to PulseChat'**
  String get tourWelcomeTitle;

  /// No description provided for @tourWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'A quick tour of what this app does for you. It takes about one minute.'**
  String get tourWelcomeBody;

  /// No description provided for @tourSosTitle.
  ///
  /// In en, this message translates to:
  /// **'Help with one button'**
  String get tourSosTitle;

  /// No description provided for @tourSosBody.
  ///
  /// In en, this message translates to:
  /// **'If you need help, press and hold the red SOS button for 2 seconds. Your family is alerted at once and can see where you are.'**
  String get tourSosBody;

  /// No description provided for @tourRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicines and appointments'**
  String get tourRemindersTitle;

  /// No description provided for @tourRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'Your reminders ring at the right time and can be read aloud. Tap Taken or Done when you have finished.'**
  String get tourRemindersBody;

  /// No description provided for @tourVoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Just say it'**
  String get tourVoiceTitle;

  /// No description provided for @tourVoiceBody.
  ///
  /// In en, this message translates to:
  /// **'Tap the microphone, or say \"Hi Po\", then say what you need, like \"call my daughter\" or \"remind me to take my medicine at 8\".'**
  String get tourVoiceBody;

  /// No description provided for @tourSafetyTitle.
  ///
  /// In en, this message translates to:
  /// **'Staying safe'**
  String get tourSafetyTitle;

  /// No description provided for @tourSafetyBody.
  ///
  /// In en, this message translates to:
  /// **'Safe Zone, fall detection and scam check are on the home screen. You can change all of them, and this tour, in Settings.'**
  String get tourSafetyBody;

  /// No description provided for @aiAssistantSwitch.
  ///
  /// In en, this message translates to:
  /// **'Smarter assistant (Gemini)'**
  String get aiAssistantSwitch;

  /// No description provided for @aiAssistantSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Understands everyday speech and several tasks at once. What you say, with your contacts\' names and reminder titles, is sent to Google Gemini. Off: everything stays on this phone.'**
  String get aiAssistantSwitchHint;

  /// No description provided for @navHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get navHealth;

  /// No description provided for @healthTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get healthTabTitle;

  /// No description provided for @stepsTitle.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get stepsTitle;

  /// No description provided for @stepsTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'steps today'**
  String get stepsTodayLabel;

  /// No description provided for @stepsGoal.
  ///
  /// In en, this message translates to:
  /// **'Goal: {goal} steps'**
  String stepsGoal(Object goal);

  /// No description provided for @stepsGoalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached today. Well done!'**
  String get stepsGoalReached;

  /// No description provided for @stepsGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily step goal'**
  String get stepsGoalTitle;

  /// No description provided for @stepsEnable.
  ///
  /// In en, this message translates to:
  /// **'Count my steps'**
  String get stepsEnable;

  /// No description provided for @stepsEnableHint.
  ///
  /// In en, this message translates to:
  /// **'Uses the phone\'s own step counter. Keep the phone with you, for example in a pocket.'**
  String get stepsEnableHint;

  /// No description provided for @stepsPermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Allow \"Physical activity\" for PulseChat to count your steps.'**
  String get stepsPermissionNeeded;

  /// No description provided for @sleepTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get sleepTitle;

  /// No description provided for @sleepLength.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String sleepLength(int hours, int minutes);

  /// No description provided for @sleepLastNight.
  ///
  /// In en, this message translates to:
  /// **'Last night: {length}'**
  String sleepLastNight(Object length);

  /// No description provided for @sleepNone.
  ///
  /// In en, this message translates to:
  /// **'No sleep recorded for last night.'**
  String get sleepNone;

  /// No description provided for @sleepLog.
  ///
  /// In en, this message translates to:
  /// **'Log my sleep'**
  String get sleepLog;

  /// No description provided for @sleepBedtime.
  ///
  /// In en, this message translates to:
  /// **'When did you go to bed?'**
  String get sleepBedtime;

  /// No description provided for @sleepWake.
  ///
  /// In en, this message translates to:
  /// **'When did you wake up?'**
  String get sleepWake;

  /// No description provided for @sleepInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please check the times: sleep must end before now and be shorter than a day.'**
  String get sleepInvalid;

  /// No description provided for @foodTitle.
  ///
  /// In en, this message translates to:
  /// **'Food and calories'**
  String get foodTitle;

  /// No description provided for @foodEaten.
  ///
  /// In en, this message translates to:
  /// **'Eaten today: {kcal} kcal'**
  String foodEaten(Object kcal);

  /// No description provided for @foodBurned.
  ///
  /// In en, this message translates to:
  /// **'Burned today: {kcal} kcal'**
  String foodBurned(Object kcal);

  /// No description provided for @foodNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing added today.'**
  String get foodNone;

  /// No description provided for @foodAdd.
  ///
  /// In en, this message translates to:
  /// **'Add food or drink'**
  String get foodAdd;

  /// No description provided for @foodQuick.
  ///
  /// In en, this message translates to:
  /// **'Quick choices (kcal for one usual serving, a guide):'**
  String get foodQuick;

  /// No description provided for @foodName.
  ///
  /// In en, this message translates to:
  /// **'Food or drink'**
  String get foodName;

  /// No description provided for @foodKcal.
  ///
  /// In en, this message translates to:
  /// **'Calories (kcal)'**
  String get foodKcal;

  /// No description provided for @foodRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String foodRemove(Object name);

  /// No description provided for @foodPhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of your food'**
  String get foodPhoto;

  /// No description provided for @foodPhotoGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get foodPhotoGallery;

  /// No description provided for @foodPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Gemini AI guesses the food and calories. You check it before it is saved.'**
  String get foodPhotoHint;

  /// No description provided for @foodPhotoWorking.
  ///
  /// In en, this message translates to:
  /// **'Gemini is looking at your food…'**
  String get foodPhotoWorking;

  /// No description provided for @foodPhotoReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Is this right?'**
  String get foodPhotoReviewTitle;

  /// No description provided for @foodPhotoReviewNote.
  ///
  /// In en, this message translates to:
  /// **'A guess from Gemini AI, not exact. Change anything that is wrong.'**
  String get foodPhotoReviewNote;

  /// No description provided for @foodPhotoTotal.
  ///
  /// In en, this message translates to:
  /// **'Total: {kcal} kcal'**
  String foodPhotoTotal(Object kcal);

  /// No description provided for @foodPhotoNotFood.
  ///
  /// In en, this message translates to:
  /// **'No food or drink was found in the photo. Please try again.'**
  String get foodPhotoNotFood;

  /// No description provided for @foodPhotoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check the photo. Please try again, or add the food yourself.'**
  String get foodPhotoFailed;

  /// No description provided for @foodPhotoTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get foodPhotoTryAgain;

  /// No description provided for @foodCheckMatches.
  ///
  /// In en, this message translates to:
  /// **'Checked with the food database: {name}, about {grams} g'**
  String foodCheckMatches(String name, int grams);

  /// No description provided for @foodCheckDiffers.
  ///
  /// In en, this message translates to:
  /// **'Gemini and the food database differ ({name}, about {grams} g). Choose one:'**
  String foodCheckDiffers(String name, int grams);

  /// No description provided for @foodCheckTable.
  ///
  /// In en, this message translates to:
  /// **'Food database: {kcal} kcal'**
  String foodCheckTable(int kcal);

  /// No description provided for @foodCheckGemini.
  ///
  /// In en, this message translates to:
  /// **'Gemini: {kcal} kcal'**
  String foodCheckGemini(int kcal);

  /// No description provided for @foodCheckAiOnly.
  ///
  /// In en, this message translates to:
  /// **'Not in the food database: Gemini AI estimate only'**
  String get foodCheckAiOnly;

  /// No description provided for @foodTableSource.
  ///
  /// In en, this message translates to:
  /// **'Food database: Indonesian Food Composition Table (TKPI), calories per 100 g.'**
  String get foodTableSource;

  /// No description provided for @foodSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search the food list'**
  String get foodSearchLabel;

  /// No description provided for @foodGramsLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount (g)'**
  String get foodGramsLabel;

  /// No description provided for @foodSearchNone.
  ///
  /// In en, this message translates to:
  /// **'Not in the food list. Type the name and calories yourself.'**
  String get foodSearchNone;

  /// No description provided for @foodGuideOf.
  ///
  /// In en, this message translates to:
  /// **'of a {kcal} kcal daily guide'**
  String foodGuideOf(Object kcal);

  /// No description provided for @foodTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s food'**
  String get foodTodayTitle;

  /// No description provided for @foodAddByName.
  ///
  /// In en, this message translates to:
  /// **'Add by name'**
  String get foodAddByName;

  /// No description provided for @foodStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Food database check'**
  String get foodStatsTitle;

  /// No description provided for @foodStatsAgree.
  ///
  /// In en, this message translates to:
  /// **'Gemini agreed with the food database {matched} of {compared} times ({percent}%)'**
  String foodStatsAgree(int matched, int compared, int percent);

  /// No description provided for @foodStatsMissing.
  ///
  /// In en, this message translates to:
  /// **'{count} foods were not in the database (Gemini only)'**
  String foodStatsMissing(int count);

  /// No description provided for @foodStatsKept.
  ///
  /// In en, this message translates to:
  /// **'You chose Gemini\'s value {count} times'**
  String foodStatsKept(int count);

  /// No description provided for @foodStatsHint.
  ///
  /// In en, this message translates to:
  /// **'Agreed means the two were within 30% of each other.'**
  String get foodStatsHint;

  /// No description provided for @foodReviewSave.
  ///
  /// In en, this message translates to:
  /// **'Save {kcal} kcal'**
  String foodReviewSave(Object kcal);

  /// No description provided for @foodPhotoSaved.
  ///
  /// In en, this message translates to:
  /// **'Added {kcal} kcal.'**
  String foodPhotoSaved(Object kcal);

  /// No description provided for @fromHealthConnect.
  ///
  /// In en, this message translates to:
  /// **'from Health Connect'**
  String get fromHealthConnect;

  /// No description provided for @readingsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Blood pressure and more'**
  String get readingsSectionTitle;

  /// No description provided for @hcTitle.
  ///
  /// In en, this message translates to:
  /// **'Health Connect'**
  String get hcTitle;

  /// No description provided for @hcIntro.
  ///
  /// In en, this message translates to:
  /// **'PulseChat reads your health data from Health Connect, where your watch\'s app and other health apps save it. PulseChat only reads it.\n\nFor a Xiaomi watch (for example the Watch S4):\n1. Open Mi Fitness and make sure the watch is synced.\n2. In Mi Fitness, open Profile, then Third-party data, then Health Connect, and allow heart rate, sleep, blood oxygen and steps.\n3. Come back here, tap Connect Health Connect, and allow PulseChat to read them.\n\nSamsung Health, Fitbit, Google Fit and other apps work the same way. No watch? Type your readings in on this page, or tell the assistant, for example \"my blood pressure is 130 over 85\".'**
  String get hcIntro;

  /// No description provided for @hcConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect Health Connect'**
  String get hcConnect;

  /// No description provided for @hcInstall.
  ///
  /// In en, this message translates to:
  /// **'Install Health Connect'**
  String get hcInstall;

  /// No description provided for @hcUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Health Connect is not available on this phone. Your steps are still counted by the phone, and you can log sleep and food here.'**
  String get hcUnavailable;

  /// No description provided for @healthGuideNote.
  ///
  /// In en, this message translates to:
  /// **'A guide to help you stay active, not medical advice.'**
  String get healthGuideNote;

  /// No description provided for @careStepsToday.
  ///
  /// In en, this message translates to:
  /// **'Today: {steps} steps'**
  String careStepsToday(Object steps);

  /// No description provided for @careSlept.
  ///
  /// In en, this message translates to:
  /// **'slept {hours} h {minutes} min'**
  String careSlept(int hours, int minutes);

  /// No description provided for @stepsNoSensor.
  ///
  /// In en, this message translates to:
  /// **'This phone has no step counter. Connect Health Connect below to see steps from a watch or another health app.'**
  String get stepsNoSensor;

  /// No description provided for @feedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get feedbackTitle;

  /// No description provided for @feedbackSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Tell us what to improve'**
  String get feedbackSettingsHint;

  /// No description provided for @feedbackIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell us what is not working well or what would make PulseChat better for you. The team reads every message.'**
  String get feedbackIntro;

  /// No description provided for @feedbackTopicQuestion.
  ///
  /// In en, this message translates to:
  /// **'What is it about?'**
  String get feedbackTopicQuestion;

  /// No description provided for @feedbackTopicAi.
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get feedbackTopicAi;

  /// No description provided for @feedbackTopicReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get feedbackTopicReminders;

  /// No description provided for @feedbackTopicSafety.
  ///
  /// In en, this message translates to:
  /// **'SOS and safety'**
  String get feedbackTopicSafety;

  /// No description provided for @feedbackTopicMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages and calls'**
  String get feedbackTopicMessages;

  /// No description provided for @feedbackTopicHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get feedbackTopicHealth;

  /// No description provided for @feedbackTopicOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get feedbackTopicOther;

  /// No description provided for @feedbackRatingQuestion.
  ///
  /// In en, this message translates to:
  /// **'How happy are you with it?'**
  String get feedbackRatingQuestion;

  /// No description provided for @feedbackRating1.
  ///
  /// In en, this message translates to:
  /// **'Very unhappy'**
  String get feedbackRating1;

  /// No description provided for @feedbackRating2.
  ///
  /// In en, this message translates to:
  /// **'Unhappy'**
  String get feedbackRating2;

  /// No description provided for @feedbackRating3.
  ///
  /// In en, this message translates to:
  /// **'Okay'**
  String get feedbackRating3;

  /// No description provided for @feedbackRating4.
  ///
  /// In en, this message translates to:
  /// **'Happy'**
  String get feedbackRating4;

  /// No description provided for @feedbackRating5.
  ///
  /// In en, this message translates to:
  /// **'Very happy'**
  String get feedbackRating5;

  /// No description provided for @feedbackMessageQuestion.
  ///
  /// In en, this message translates to:
  /// **'What happened, or what should we improve?'**
  String get feedbackMessageQuestion;

  /// No description provided for @feedbackMessageHint.
  ///
  /// In en, this message translates to:
  /// **'For example: the assistant did not understand me when I asked to call my son.'**
  String get feedbackMessageHint;

  /// No description provided for @feedbackIncludeChat.
  ///
  /// In en, this message translates to:
  /// **'Include my last AI chat messages'**
  String get feedbackIncludeChat;

  /// No description provided for @feedbackIncludeChatHint.
  ///
  /// In en, this message translates to:
  /// **'The last {count} lines, to help us see what went wrong.'**
  String feedbackIncludeChatHint(int count);

  /// No description provided for @feedbackSend.
  ///
  /// In en, this message translates to:
  /// **'Send feedback'**
  String get feedbackSend;

  /// No description provided for @feedbackThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you! Your feedback helps us improve PulseChat.'**
  String get feedbackThanks;

  /// No description provided for @feedbackNeedSomething.
  ///
  /// In en, this message translates to:
  /// **'Choose a face or write a few words first.'**
  String get feedbackNeedSomething;

  /// No description provided for @feedbackPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Sent with your account, language and whether you are an elderly user or a caregiver, so the team can understand it. It is never shared with your family.'**
  String get feedbackPrivacy;

  /// No description provided for @confirmFeedback.
  ///
  /// In en, this message translates to:
  /// **'Sorry it didn\'t work well. Would you like to give feedback?'**
  String get confirmFeedback;

  /// No description provided for @openingFeedback.
  ///
  /// In en, this message translates to:
  /// **'Opening the feedback form.'**
  String get openingFeedback;

  /// No description provided for @spokenLast.
  ///
  /// In en, this message translates to:
  /// **'Said just now'**
  String get spokenLast;

  /// No description provided for @remindersBannerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reminders coming up · Tap to add one'**
  String get remindersBannerEmpty;

  /// No description provided for @messageOptionsHint.
  ///
  /// In en, this message translates to:
  /// **'show options: react, reply, copy, check for scam and more'**
  String get messageOptionsHint;

  /// No description provided for @messageCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get messageCopy;

  /// No description provided for @messageCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied. To paste, press and hold the message box, then tap Paste.'**
  String get messageCopied;

  /// No description provided for @messageSelectText.
  ///
  /// In en, this message translates to:
  /// **'Select part of the text'**
  String get messageSelectText;

  /// No description provided for @messageScamCheckDetail.
  ///
  /// In en, this message translates to:
  /// **'Not sure about this message? Check it now.'**
  String get messageScamCheckDetail;

  /// No description provided for @messageReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get messageReply;

  /// No description provided for @messageForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get messageForward;

  /// No description provided for @messageShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get messageShare;

  /// No description provided for @messageInfo.
  ///
  /// In en, this message translates to:
  /// **'Message info'**
  String get messageInfo;

  /// No description provided for @messageDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get messageDelete;

  /// No description provided for @messageActionFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Check the internet and try again.'**
  String get messageActionFailed;

  /// No description provided for @messageForwardTo.
  ///
  /// In en, this message translates to:
  /// **'Forward to'**
  String get messageForwardTo;

  /// No description provided for @messageForwarded.
  ///
  /// In en, this message translates to:
  /// **'Forwarded to {name}'**
  String messageForwarded(String name);

  /// No description provided for @messageInfoSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get messageInfoSent;

  /// No description provided for @messageInfoReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get messageInfoReceived;

  /// No description provided for @messageInfoNotRead.
  ///
  /// In en, this message translates to:
  /// **'Not read yet'**
  String get messageInfoNotRead;

  /// No description provided for @messageDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete for everyone?'**
  String get messageDeleteTitle;

  /// No description provided for @messageDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The message will be removed for both of you, and \"This message was deleted\" is shown instead.'**
  String get messageDeleteBody;

  /// No description provided for @messageDeleted.
  ///
  /// In en, this message translates to:
  /// **'This message was deleted'**
  String get messageDeleted;

  /// No description provided for @messageDeletedByYou.
  ///
  /// In en, this message translates to:
  /// **'You deleted this message'**
  String get messageDeletedByYou;

  /// No description provided for @messageForwardedLabel.
  ///
  /// In en, this message translates to:
  /// **'Forwarded'**
  String get messageForwardedLabel;

  /// No description provided for @messageReactions.
  ///
  /// In en, this message translates to:
  /// **'Reactions: {emojis}'**
  String messageReactions(String emojis);

  /// No description provided for @messageRemoveReaction.
  ///
  /// In en, this message translates to:
  /// **'remove your reaction'**
  String get messageRemoveReaction;

  /// No description provided for @replyYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get replyYou;

  /// No description provided for @replyingTo.
  ///
  /// In en, this message translates to:
  /// **'Replying to {name}'**
  String replyingTo(String name);

  /// No description provided for @cancelReply.
  ///
  /// In en, this message translates to:
  /// **'Cancel reply'**
  String get cancelReply;

  /// No description provided for @screenTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Screen time'**
  String get screenTimeTitle;

  /// No description provided for @screenTimeIntro.
  ///
  /// In en, this message translates to:
  /// **'See how long you use the phone each day, and how much time you spend away from the screen.'**
  String get screenTimeIntro;

  /// No description provided for @screenTimeAllow.
  ///
  /// In en, this message translates to:
  /// **'Turn on screen time'**
  String get screenTimeAllow;

  /// No description provided for @screenTimeAllowHint.
  ///
  /// In en, this message translates to:
  /// **'Your phone opens \"Usage access\". Tap PulseChat, switch it on, then come back.'**
  String get screenTimeAllowHint;

  /// No description provided for @screenTimeOnToday.
  ///
  /// In en, this message translates to:
  /// **'On the screen today'**
  String get screenTimeOnToday;

  /// No description provided for @screenTimeOffToday.
  ///
  /// In en, this message translates to:
  /// **'Away from the screen today (7 am – 10 pm)'**
  String get screenTimeOffToday;

  /// No description provided for @screenTimeLegendOn.
  ///
  /// In en, this message translates to:
  /// **'on screen'**
  String get screenTimeLegendOn;

  /// No description provided for @screenTimeLegendOff.
  ///
  /// In en, this message translates to:
  /// **'away from the screen'**
  String get screenTimeLegendOff;

  /// No description provided for @screenTimeBalanced.
  ///
  /// In en, this message translates to:
  /// **'Good balance. Keep taking breaks away from the screen.'**
  String get screenTimeBalanced;

  /// No description provided for @screenTimeHigh.
  ///
  /// In en, this message translates to:
  /// **'That is a lot of screen time today. Rest your eyes for a few minutes every hour, or take a short walk.'**
  String get screenTimeHigh;

  /// No description provided for @screenTimeLateNight.
  ///
  /// In en, this message translates to:
  /// **'You used the phone late last night. Putting it away by 10 pm helps you sleep better.'**
  String get screenTimeLateNight;

  /// No description provided for @screenTimeFailed.
  ///
  /// In en, this message translates to:
  /// **'Screen time could not be read right now. Try again later.'**
  String get screenTimeFailed;

  /// No description provided for @screenTimeRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get screenTimeRefresh;

  /// No description provided for @healthReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Health report'**
  String get healthReportTitle;

  /// No description provided for @healthReportButton.
  ///
  /// In en, this message translates to:
  /// **'My health report'**
  String get healthReportButton;

  /// No description provided for @healthReportButtonHint.
  ///
  /// In en, this message translates to:
  /// **'Steps, sleep, screen time, food and readings in charts, to share with family or a doctor.'**
  String get healthReportButtonHint;

  /// No description provided for @healthReportIntro.
  ///
  /// In en, this message translates to:
  /// **'Everything from your Health tab in one place. Family who you share your well-being with also see these charts.'**
  String get healthReportIntro;

  /// No description provided for @healthReportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No health data yet. Count your steps, log your sleep or add a reading on the Health tab.'**
  String get healthReportEmpty;

  /// No description provided for @healthReportHighlights.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get healthReportHighlights;

  /// No description provided for @healthReportCharts.
  ///
  /// In en, this message translates to:
  /// **'Charts'**
  String get healthReportCharts;

  /// No description provided for @healthReportShare.
  ///
  /// In en, this message translates to:
  /// **'Share as PDF'**
  String get healthReportShare;

  /// No description provided for @healthReportPdfName.
  ///
  /// In en, this message translates to:
  /// **'Health report'**
  String get healthReportPdfName;

  /// No description provided for @healthReportLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get healthReportLast7;

  /// No description provided for @healthReportLast14.
  ///
  /// In en, this message translates to:
  /// **'Last 14 days'**
  String get healthReportLast14;

  /// No description provided for @healthReportAvgSteps.
  ///
  /// In en, this message translates to:
  /// **'Average steps: {steps} a day'**
  String healthReportAvgSteps(String steps);

  /// No description provided for @healthReportAvgSleep.
  ///
  /// In en, this message translates to:
  /// **'Average sleep: {length} a night'**
  String healthReportAvgSleep(String length);

  /// No description provided for @healthReportAvgScreen.
  ///
  /// In en, this message translates to:
  /// **'Average screen time: {length} a day'**
  String healthReportAvgScreen(String length);

  /// No description provided for @healthReportLateNight.
  ///
  /// In en, this message translates to:
  /// **'Days with phone use late at night: {count}'**
  String healthReportLateNight(int count);

  /// No description provided for @healthReportOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Readings outside the usual range: {count}'**
  String healthReportOutOfRange(int count);

  /// No description provided for @healthReportUrgent.
  ///
  /// In en, this message translates to:
  /// **'Readings that need a doctor soon: {count}'**
  String healthReportUrgent(int count);

  /// No description provided for @healthReportAllNormal.
  ///
  /// In en, this message translates to:
  /// **'All health readings were in the usual range.'**
  String get healthReportAllNormal;

  /// No description provided for @healthChartSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps each day'**
  String get healthChartSteps;

  /// No description provided for @healthChartSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep each night (hours)'**
  String get healthChartSleep;

  /// No description provided for @healthChartScreen.
  ///
  /// In en, this message translates to:
  /// **'Screen time each day (hours)'**
  String get healthChartScreen;

  /// No description provided for @healthChartCalories.
  ///
  /// In en, this message translates to:
  /// **'Food eaten each day (kcal)'**
  String get healthChartCalories;

  /// No description provided for @healthChartReading.
  ///
  /// In en, this message translates to:
  /// **'{type} ({unit})'**
  String healthChartReading(String type, String unit);

  /// No description provided for @healthSeriesSystolic.
  ///
  /// In en, this message translates to:
  /// **'Top number'**
  String get healthSeriesSystolic;

  /// No description provided for @healthSeriesDiastolic.
  ///
  /// In en, this message translates to:
  /// **'Bottom number'**
  String get healthSeriesDiastolic;

  /// No description provided for @healthSeriesKcal.
  ///
  /// In en, this message translates to:
  /// **'kcal eaten'**
  String get healthSeriesKcal;

  /// No description provided for @healthChartHighFrom.
  ///
  /// In en, this message translates to:
  /// **'High from {value}'**
  String healthChartHighFrom(String value);

  /// No description provided for @summaryFood.
  ///
  /// In en, this message translates to:
  /// **'Eaten'**
  String get summaryFood;

  /// No description provided for @emptyChatsTitle.
  ///
  /// In en, this message translates to:
  /// **'No chats yet'**
  String get emptyChatsTitle;

  /// No description provided for @emptyChatsBody.
  ///
  /// In en, this message translates to:
  /// **'Ask your family to link with you in their PulseChat app. Their request will appear here to approve.'**
  String get emptyChatsBody;

  /// No description provided for @emptyLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'No one linked yet'**
  String get emptyLinkedTitle;

  /// No description provided for @emptyLinkedBody.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Link an elderly user\" and enter the email they registered with.'**
  String get emptyLinkedBody;

  /// No description provided for @emptyAlertsBody.
  ///
  /// In en, this message translates to:
  /// **'You will see SOS, fall and Safe Zone alerts here.'**
  String get emptyAlertsBody;

  /// No description provided for @learnMore.
  ///
  /// In en, this message translates to:
  /// **'Learn more'**
  String get learnMore;

  /// No description provided for @openMyProfile.
  ///
  /// In en, this message translates to:
  /// **'Open my profile'**
  String get openMyProfile;

  /// No description provided for @scamCheckIntroShort.
  ///
  /// In en, this message translates to:
  /// **'Check your chats for scams. The app only gives advice.'**
  String get scamCheckIntroShort;

  /// No description provided for @scamChatSectionShort.
  ///
  /// In en, this message translates to:
  /// **'Choose a chat to check it for scams.'**
  String get scamChatSectionShort;

  /// No description provided for @outingShort.
  ///
  /// In en, this message translates to:
  /// **'Tell your family what you are doing.'**
  String get outingShort;

  /// No description provided for @alarmShort.
  ///
  /// In en, this message translates to:
  /// **'Full screen with the alarm sound, even on silent.'**
  String get alarmShort;

  /// No description provided for @wakeWordShort.
  ///
  /// In en, this message translates to:
  /// **'Say \"Hi Po\", then what you need.'**
  String get wakeWordShort;

  /// No description provided for @checkInShort.
  ///
  /// In en, this message translates to:
  /// **'A daily \"I\'m OK\", so your family knows you are fine.'**
  String get checkInShort;

  /// No description provided for @aiAssistantShort.
  ///
  /// In en, this message translates to:
  /// **'Gemini AI understands everyday speech.'**
  String get aiAssistantShort;

  /// No description provided for @shareWellbeingShort.
  ///
  /// In en, this message translates to:
  /// **'Your mood and reminders, never what you type.'**
  String get shareWellbeingShort;

  /// No description provided for @healthIntroShort.
  ///
  /// In en, this message translates to:
  /// **'Write down your readings here.'**
  String get healthIntroShort;

  /// No description provided for @healthReportShort.
  ///
  /// In en, this message translates to:
  /// **'Everything from your Health tab in one place.'**
  String get healthReportShort;

  /// No description provided for @hcIntroShort.
  ///
  /// In en, this message translates to:
  /// **'Connect Health Connect to see the heart rate, blood oxygen, sleep and steps your watch or health apps record.'**
  String get hcIntroShort;

  /// No description provided for @linkPrivacyShort.
  ///
  /// In en, this message translates to:
  /// **'What you will receive once they approve.'**
  String get linkPrivacyShort;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// No description provided for @fallDetectionShort.
  ///
  /// In en, this message translates to:
  /// **'After a hard fall, the phone asks if you are OK. If you do not answer in 15 seconds, help is requested.'**
  String get fallDetectionShort;

  /// No description provided for @monitoringOnShort.
  ///
  /// In en, this message translates to:
  /// **'Checked every 15 seconds'**
  String get monitoringOnShort;

  /// No description provided for @otherPlacesShort.
  ///
  /// In en, this message translates to:
  /// **'You are safe in any of these places too.'**
  String get otherPlacesShort;

  /// No description provided for @privacyWhatShort.
  ///
  /// In en, this message translates to:
  /// **'Your details, contacts, reminders and safety information.'**
  String get privacyWhatShort;

  /// No description provided for @privacyWhoShort.
  ///
  /// In en, this message translates to:
  /// **'Only you and the family or caregivers you approve.'**
  String get privacyWhoShort;

  /// No description provided for @privacyWhereShort.
  ///
  /// In en, this message translates to:
  /// **'On this phone, and in Google Firebase in Malaysia.'**
  String get privacyWhereShort;

  /// No description provided for @privacyRightsShort.
  ///
  /// In en, this message translates to:
  /// **'See, correct or delete your information at any time.'**
  String get privacyRightsShort;

  /// No description provided for @loadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loadingLabel;

  /// No description provided for @callByPhoneInstead.
  ///
  /// In en, this message translates to:
  /// **'Call by phone instead'**
  String get callByPhoneInstead;

  /// No description provided for @feedbackOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'Sorry it didn\'t work well'**
  String get feedbackOfferTitle;

  /// No description provided for @feedbackOfferBody.
  ///
  /// In en, this message translates to:
  /// **'Tell us what went wrong, and we will make PulseChat better.'**
  String get feedbackOfferBody;

  /// No description provided for @feedbackGive.
  ///
  /// In en, this message translates to:
  /// **'Give feedback'**
  String get feedbackGive;

  /// No description provided for @feedbackNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get feedbackNotNow;

  /// No description provided for @feedbackDeclined.
  ///
  /// In en, this message translates to:
  /// **'No problem. You can send feedback any time from Profile.'**
  String get feedbackDeclined;

  /// No description provided for @assistantModeAi.
  ///
  /// In en, this message translates to:
  /// **'Gemini AI · ask me anything'**
  String get assistantModeAi;

  /// No description provided for @assistantModeBasic.
  ///
  /// In en, this message translates to:
  /// **'Basic mode · prepared replies'**
  String get assistantModeBasic;

  /// No description provided for @checkInHide.
  ///
  /// In en, this message translates to:
  /// **'Hide until tomorrow'**
  String get checkInHide;

  /// No description provided for @contactsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search contacts'**
  String get contactsSearch;

  /// No description provided for @contactsSearchClose.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get contactsSearchClose;

  /// No description provided for @contactsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search name or number'**
  String get contactsSearchHint;

  /// No description provided for @contactsInviteFriends.
  ///
  /// In en, this message translates to:
  /// **'Invite friends'**
  String get contactsInviteFriends;

  /// No description provided for @contactsInviteFriendsHint.
  ///
  /// In en, this message translates to:
  /// **'Ask family and friends to join PulseChat'**
  String get contactsInviteFriendsHint;

  /// No description provided for @contactsInviteMessage.
  ///
  /// In en, this message translates to:
  /// **'Hi! I use PulseChat to keep in touch with family and stay safe. Please install PulseChat and register with your phone number, so we can chat and make video calls.'**
  String get contactsInviteMessage;

  /// No description provided for @contactsAddHint.
  ///
  /// In en, this message translates to:
  /// **'Add family and friends who use PulseChat'**
  String get contactsAddHint;

  /// No description provided for @contactsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add the people you call most, and someone to call in an emergency.'**
  String get contactsEmptyHint;

  /// No description provided for @contactsNoResults.
  ///
  /// In en, this message translates to:
  /// **'No contacts found'**
  String get contactsNoResults;

  /// No description provided for @contactsNoResultsHint.
  ///
  /// In en, this message translates to:
  /// **'Try another name or number, or choose “All”.'**
  String get contactsNoResultsHint;

  /// No description provided for @contactsTrustedSection.
  ///
  /// In en, this message translates to:
  /// **'Trusted contacts'**
  String get contactsTrustedSection;

  /// No description provided for @contactsOtherSection.
  ///
  /// In en, this message translates to:
  /// **'Other contacts'**
  String get contactsOtherSection;

  /// No description provided for @contactsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get contactsFilterAll;

  /// No description provided for @contactsFilterCaregivers.
  ///
  /// In en, this message translates to:
  /// **'Caregivers'**
  String get contactsFilterCaregivers;

  /// No description provided for @contactsFilterElderly.
  ///
  /// In en, this message translates to:
  /// **'Elderly'**
  String get contactsFilterElderly;

  /// No description provided for @contactsSortAZ.
  ///
  /// In en, this message translates to:
  /// **'A–Z'**
  String get contactsSortAZ;

  /// No description provided for @contactMessageTooltip.
  ///
  /// In en, this message translates to:
  /// **'Message {name}'**
  String contactMessageTooltip(String name);

  /// No description provided for @contactPhoneTooltip.
  ///
  /// In en, this message translates to:
  /// **'Call {name} by phone'**
  String contactPhoneTooltip(String name);

  /// No description provided for @contactOnApp.
  ///
  /// In en, this message translates to:
  /// **'On PulseChat · {role}'**
  String contactOnApp(String role);

  /// No description provided for @contactActionMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get contactActionMessage;

  /// No description provided for @contactActionPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get contactActionPhone;

  /// No description provided for @contactActionInvite.
  ///
  /// In en, this message translates to:
  /// **'Invite'**
  String get contactActionInvite;

  /// No description provided for @contactEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get contactEmailLabel;

  /// No description provided for @contactLinkedNote.
  ///
  /// In en, this message translates to:
  /// **'{name} linked their PulseChat account to yours: you can message, voice call and video call them here. “Phone” uses your phone line and works without internet.'**
  String contactLinkedNote(String name);

  /// No description provided for @contactNotOnAppNote.
  ///
  /// In en, this message translates to:
  /// **'{name} is not on PulseChat yet, so calls use your phone line. Invite them to chat and video call.'**
  String contactNotOnAppNote(String name);

  /// No description provided for @contactElderlyOnAppNote.
  ///
  /// In en, this message translates to:
  /// **'{name} also uses PulseChat. Calls use your phone line; chats and video calls in PulseChat are with family and caregivers who link to you.'**
  String contactElderlyOnAppNote(String name);

  /// No description provided for @contactCaregiverOnAppNote.
  ///
  /// In en, this message translates to:
  /// **'{name} has a PulseChat caregiver account. To message and video call here and get your alerts, ask them to send you a link request from their app.'**
  String contactCaregiverOnAppNote(String name);

  /// No description provided for @sharingOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get sharingOn;

  /// No description provided for @sharingOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get sharingOff;

  /// No description provided for @sharingWellbeingTitle.
  ///
  /// In en, this message translates to:
  /// **'Well-being summary'**
  String get sharingWellbeingTitle;

  /// No description provided for @sharingTitle.
  ///
  /// In en, this message translates to:
  /// **'What {name} can see'**
  String sharingTitle(String name);

  /// No description provided for @sharingPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Sharing and alerts'**
  String get sharingPageTitle;

  /// No description provided for @sharingLinkEnded.
  ///
  /// In en, this message translates to:
  /// **'This caregiver is no longer linked.'**
  String get sharingLinkEnded;

  /// No description provided for @sharingSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get sharingSaved;

  /// No description provided for @sharingIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose which alerts {name} gets and what they can see. You can change this any time.'**
  String sharingIntro(String name);

  /// No description provided for @sharingTheyGet.
  ///
  /// In en, this message translates to:
  /// **'They get:'**
  String get sharingTheyGet;

  /// No description provided for @sharingEmergencyWhen.
  ///
  /// In en, this message translates to:
  /// **'When: you press SOS, or a fall is detected and you do not cancel it.'**
  String get sharingEmergencyWhen;

  /// No description provided for @sharingEmergencyItemAlert.
  ///
  /// In en, this message translates to:
  /// **'An urgent alert on their phone, even when their app is closed'**
  String get sharingEmergencyItemAlert;

  /// No description provided for @sharingEmergencyItemLocation.
  ///
  /// In en, this message translates to:
  /// **'Where you are at that moment, on a map'**
  String get sharingEmergencyItemLocation;

  /// No description provided for @sharingEmergencyItemCall.
  ///
  /// In en, this message translates to:
  /// **'Your phone number, to call you back straight away'**
  String get sharingEmergencyItemCall;

  /// No description provided for @sharingEmergencyOffNote.
  ///
  /// In en, this message translates to:
  /// **'{name} will not be told if you need help. Keep this on for at least one family member.'**
  String sharingEmergencyOffNote(String name);

  /// No description provided for @sharingSafeZoneWhen.
  ///
  /// In en, this message translates to:
  /// **'When: you leave a Safe Zone you set up, for example home.'**
  String get sharingSafeZoneWhen;

  /// No description provided for @sharingSafeZoneItemZone.
  ///
  /// In en, this message translates to:
  /// **'Which Safe Zone you left, and when'**
  String get sharingSafeZoneItemZone;

  /// No description provided for @sharingSafeZoneItemLocation.
  ///
  /// In en, this message translates to:
  /// **'Where you are, on a map'**
  String get sharingSafeZoneItemLocation;

  /// No description provided for @sharingWellbeingWhen.
  ///
  /// In en, this message translates to:
  /// **'When: updated through the day while you use PulseChat. They can also download a weekly report.'**
  String get sharingWellbeingWhen;

  /// No description provided for @sharingItemMood.
  ///
  /// In en, this message translates to:
  /// **'Your mood from the Well-being Chat (never what you type)'**
  String get sharingItemMood;

  /// No description provided for @sharingItemReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders and medicines done, snoozed or missed'**
  String get sharingItemReminders;

  /// No description provided for @sharingItemCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Your daily check-in, and when you last used the app'**
  String get sharingItemCheckIn;

  /// No description provided for @sharingItemActivity.
  ///
  /// In en, this message translates to:
  /// **'Steps, sleep and food (calories) each day'**
  String get sharingItemActivity;

  /// No description provided for @sharingItemScreen.
  ///
  /// In en, this message translates to:
  /// **'Screen time and time away from the phone'**
  String get sharingItemScreen;

  /// No description provided for @sharingItemHealth.
  ///
  /// In en, this message translates to:
  /// **'Health readings: blood pressure, blood sugar, heart rate and weight'**
  String get sharingItemHealth;

  /// No description provided for @sharingItemReport.
  ///
  /// In en, this message translates to:
  /// **'Charts of all of this, and a weekly PDF report'**
  String get sharingItemReport;

  /// No description provided for @sharingNeverTitle.
  ///
  /// In en, this message translates to:
  /// **'Never shared'**
  String get sharingNeverTitle;

  /// No description provided for @sharingNeverBody.
  ///
  /// In en, this message translates to:
  /// **'Your messages with other people, what you type to the AI Assistant, your contacts and your photos.'**
  String get sharingNeverBody;

  /// No description provided for @sharingStopAll.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing with {name}'**
  String sharingStopAll(String name);

  /// No description provided for @phoneCheckChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking PulseChat…'**
  String get phoneCheckChecking;

  /// No description provided for @phoneCheckOnApp.
  ///
  /// In en, this message translates to:
  /// **'On PulseChat: {name} ({role})'**
  String phoneCheckOnApp(String name, String role);

  /// No description provided for @phoneCheckNotOnApp.
  ///
  /// In en, this message translates to:
  /// **'This number is not on PulseChat. You can still save it and call by phone, or invite them later.'**
  String get phoneCheckNotOnApp;

  /// No description provided for @phoneCheckUnknown.
  ///
  /// In en, this message translates to:
  /// **'Could not check PulseChat right now. You can still save the number.'**
  String get phoneCheckUnknown;

  /// No description provided for @phoneCheckUseName.
  ///
  /// In en, this message translates to:
  /// **'Use the name “{name}”'**
  String phoneCheckUseName(String name);

  /// No description provided for @contactUseOtherName.
  ///
  /// In en, this message translates to:
  /// **'Use a different name'**
  String get contactUseOtherName;

  /// No description provided for @contactAlreadySavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Already in your contacts'**
  String get contactAlreadySavedTitle;

  /// No description provided for @contactAlreadySavedBody.
  ///
  /// In en, this message translates to:
  /// **'This number is already saved as {name}. Open that contact to change it, or to invite them to connect.'**
  String contactAlreadySavedBody(String name);

  /// No description provided for @contactOpenExisting.
  ///
  /// In en, this message translates to:
  /// **'Open contact'**
  String get contactOpenExisting;

  /// No description provided for @errorUnlikelyPhone.
  ///
  /// In en, this message translates to:
  /// **'This number does not look real. Please check it.'**
  String get errorUnlikelyPhone;

  /// No description provided for @errorOwnNumber.
  ///
  /// In en, this message translates to:
  /// **'This is your own number. Enter the number of the person you want to add.'**
  String get errorOwnNumber;

  /// No description provided for @phoneCheckNotOnAppBlocked.
  ///
  /// In en, this message translates to:
  /// **'This number is not on PulseChat, so it cannot be added. Invite them to join first.'**
  String get phoneCheckNotOnAppBlocked;

  /// No description provided for @contactNotOnAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Not on PulseChat yet'**
  String get contactNotOnAppTitle;

  /// No description provided for @contactMustBeOnApp.
  ///
  /// In en, this message translates to:
  /// **'Only people who use PulseChat can be added. Ask them to install PulseChat and register with this phone number, then add them again.'**
  String get contactMustBeOnApp;

  /// No description provided for @contactCheckNeeded.
  ///
  /// In en, this message translates to:
  /// **'Could not check whether this number uses PulseChat. Connect to the internet and try again.'**
  String get contactCheckNeeded;

  /// No description provided for @profileSetPhoto.
  ///
  /// In en, this message translates to:
  /// **'Set photo'**
  String get profileSetPhoto;

  /// No description provided for @profileEditInfo.
  ///
  /// In en, this message translates to:
  /// **'Edit info'**
  String get profileEditInfo;

  /// No description provided for @profileMobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get profileMobile;

  /// No description provided for @profileNoPhone.
  ///
  /// In en, this message translates to:
  /// **'Add your phone number'**
  String get profileNoPhone;

  /// No description provided for @profileCalledBy.
  ///
  /// In en, this message translates to:
  /// **'What the assistant calls you'**
  String get profileCalledBy;

  /// No description provided for @healthAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to Health'**
  String get healthAddTitle;

  /// No description provided for @healthHoursShort.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get healthHoursShort;

  /// No description provided for @formFixHighlighted.
  ///
  /// In en, this message translates to:
  /// **'Please fill in or correct the highlighted part first.'**
  String get formFixHighlighted;

  /// No description provided for @phoneCountrySearch.
  ///
  /// In en, this message translates to:
  /// **'Search country or code'**
  String get phoneCountrySearch;

  /// No description provided for @micButton.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get micButton;

  /// No description provided for @micDictateHint.
  ///
  /// In en, this message translates to:
  /// **'Say your message: the words appear for you to check, then send.'**
  String get micDictateHint;

  /// No description provided for @micVoiceHint.
  ///
  /// In en, this message translates to:
  /// **'Record your voice and send it as it is.'**
  String get micVoiceHint;

  /// No description provided for @chatKeyboardMode.
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get chatKeyboardMode;

  /// No description provided for @chatVoiceMode.
  ///
  /// In en, this message translates to:
  /// **'Hold to talk mode'**
  String get chatVoiceMode;

  /// No description provided for @chatHoldToTalk.
  ///
  /// In en, this message translates to:
  /// **'Hold to talk'**
  String get chatHoldToTalk;

  /// No description provided for @chatHoldToTalkHint.
  ///
  /// In en, this message translates to:
  /// **'Hold to record a voice message, let go to send. Or tap once to record, then press Send.'**
  String get chatHoldToTalkHint;

  /// No description provided for @chatReleaseToSend.
  ///
  /// In en, this message translates to:
  /// **'Release to send'**
  String get chatReleaseToSend;

  /// No description provided for @chatReleaseToCancel.
  ///
  /// In en, this message translates to:
  /// **'Release to cancel'**
  String get chatReleaseToCancel;

  /// No description provided for @chatSlideUpToCancel.
  ///
  /// In en, this message translates to:
  /// **'Slide up to cancel'**
  String get chatSlideUpToCancel;

  /// No description provided for @chatMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get chatMore;

  /// No description provided for @healthTipsTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s tips for you'**
  String get healthTipsTitle;

  /// No description provided for @healthAboutPrompt.
  ///
  /// In en, this message translates to:
  /// **'Add your height in Profile for goals that fit you'**
  String get healthAboutPrompt;

  /// No description provided for @healthAboutPrivacy.
  ///
  /// In en, this message translates to:
  /// **'For tips, Gemini AI gets these with your health records, but never your name.'**
  String get healthAboutPrivacy;

  /// No description provided for @healthBasedOn.
  ///
  /// In en, this message translates to:
  /// **'Based on {details}'**
  String healthBasedOn(String details);

  /// No description provided for @healthBasedAge.
  ///
  /// In en, this message translates to:
  /// **'{age} years'**
  String healthBasedAge(int age);

  /// No description provided for @healthDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'My health details'**
  String get healthDetailsTitle;

  /// No description provided for @healthDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Add your height for health goals that fit you'**
  String get healthDetailsHint;

  /// No description provided for @healthDetailsIntro.
  ///
  /// In en, this message translates to:
  /// **'Your age, height and sex help the Health tab suggest tips and goals that fit you.'**
  String get healthDetailsIntro;

  /// No description provided for @healthDetailsNoAge.
  ///
  /// In en, this message translates to:
  /// **'Not given'**
  String get healthDetailsNoAge;

  /// No description provided for @healthDetailsAuto.
  ///
  /// In en, this message translates to:
  /// **'Also used, without asking: your weight from your latest weight reading, how much you move from your steps, and your conditions and allergies from your medical card.'**
  String get healthDetailsAuto;

  /// No description provided for @healthDetailsSaved.
  ///
  /// In en, this message translates to:
  /// **'Health details saved'**
  String get healthDetailsSaved;

  /// No description provided for @healthGoalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggested goals for you'**
  String get healthGoalsTitle;

  /// No description provided for @healthGoalSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps a day'**
  String get healthGoalSteps;

  /// No description provided for @healthGoalSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep a night'**
  String get healthGoalSleep;

  /// No description provided for @healthGoalFood.
  ///
  /// In en, this message translates to:
  /// **'Food a day'**
  String get healthGoalFood;

  /// No description provided for @healthGoalNow.
  ///
  /// In en, this message translates to:
  /// **'Now {value}'**
  String healthGoalNow(String value);

  /// No description provided for @healthGoalsUse.
  ///
  /// In en, this message translates to:
  /// **'Set as my goals'**
  String get healthGoalsUse;

  /// No description provided for @healthGoalsSet.
  ///
  /// In en, this message translates to:
  /// **'Your goals are updated'**
  String get healthGoalsSet;

  /// No description provided for @healthGoalsInUse.
  ///
  /// In en, this message translates to:
  /// **'These are your goals now'**
  String get healthGoalsInUse;

  /// No description provided for @healthGoalsWhyBasic.
  ///
  /// In en, this message translates to:
  /// **'Based on your age, height, weight and how much you move, building up slowly from what you do now. Ask your doctor if you are not sure.'**
  String get healthGoalsWhyBasic;

  /// No description provided for @healthAboutAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get healthAboutAdd;

  /// No description provided for @healthAboutEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get healthAboutEdit;

  /// No description provided for @healthAboutHeight.
  ///
  /// In en, this message translates to:
  /// **'Height (cm)'**
  String get healthAboutHeight;

  /// No description provided for @healthAboutSex.
  ///
  /// In en, this message translates to:
  /// **'Sex'**
  String get healthAboutSex;

  /// No description provided for @healthAboutMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get healthAboutMale;

  /// No description provided for @healthAboutFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get healthAboutFemale;

  /// No description provided for @healthAboutSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get healthAboutSave;

  /// No description provided for @healthAboutBadHeight.
  ///
  /// In en, this message translates to:
  /// **'Enter your height in cm, like 160'**
  String get healthAboutBadHeight;

  /// No description provided for @healthTipsAiBadge.
  ///
  /// In en, this message translates to:
  /// **'Gemini AI'**
  String get healthTipsAiBadge;

  /// No description provided for @healthTipsLoading.
  ///
  /// In en, this message translates to:
  /// **'Preparing your tips...'**
  String get healthTipsLoading;

  /// No description provided for @healthTipsRefresh.
  ///
  /// In en, this message translates to:
  /// **'New tips'**
  String get healthTipsRefresh;

  /// No description provided for @healthTipsReadAloud.
  ///
  /// In en, this message translates to:
  /// **'Read the tips aloud'**
  String get healthTipsReadAloud;

  /// No description provided for @healthTipsNote.
  ///
  /// In en, this message translates to:
  /// **'General tips from AI based on your records, not medical advice. Ask your doctor before starting a new exercise.'**
  String get healthTipsNote;

  /// No description provided for @healthTipsOffline.
  ///
  /// In en, this message translates to:
  /// **'Gemini AI could not be reached, so these are simple tips. Tap New tips to try again.'**
  String get healthTipsOffline;

  /// No description provided for @healthTipsUrgentTitle.
  ///
  /// In en, this message translates to:
  /// **'Please rest today'**
  String get healthTipsUrgentTitle;

  /// No description provided for @healthTipsUrgent.
  ///
  /// In en, this message translates to:
  /// **'Your {reading} ({value}) is very high or very low. Do not exercise today. Sit down, rest and call your doctor or family now.'**
  String healthTipsUrgent(String reading, String value);

  /// No description provided for @healthTipCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Measure again later'**
  String get healthTipCheckTitle;

  /// No description provided for @healthTipCheckDetail.
  ///
  /// In en, this message translates to:
  /// **'One of your readings is outside the usual range. Rest, measure again later, and tell your family or doctor if it stays the same.'**
  String get healthTipCheckDetail;

  /// No description provided for @healthTipGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Well done on your steps'**
  String get healthTipGoalTitle;

  /// No description provided for @healthTipGoalDetail.
  ///
  /// In en, this message translates to:
  /// **'You reached your step goal. Rest now, or stand holding a chair and lift one foot for 10 seconds, to help your balance.'**
  String get healthTipGoalDetail;

  /// No description provided for @healthTipWalkTitle.
  ///
  /// In en, this message translates to:
  /// **'Take a short, slow walk'**
  String get healthTipWalkTitle;

  /// No description provided for @healthTipWalkDetail.
  ///
  /// In en, this message translates to:
  /// **'Walk slowly for 10 minutes, for example after a meal, in the morning or evening. Stop if you feel dizzy or out of breath.'**
  String get healthTipWalkDetail;

  /// No description provided for @healthTipStretchTitle.
  ///
  /// In en, this message translates to:
  /// **'Stretch in your chair'**
  String get healthTipStretchTitle;

  /// No description provided for @healthTipStretchDetail.
  ///
  /// In en, this message translates to:
  /// **'Sit in a firm chair. Slowly straighten each leg and roll your shoulders, 5 times each.'**
  String get healthTipStretchDetail;

  /// No description provided for @healthTipSleepTitle.
  ///
  /// In en, this message translates to:
  /// **'Rest well tonight'**
  String get healthTipSleepTitle;

  /// No description provided for @healthTipSleepDetail.
  ///
  /// In en, this message translates to:
  /// **'You slept less than 6 hours. Go to bed at the same time each night and avoid coffee or tea after lunch.'**
  String get healthTipSleepDetail;

  /// No description provided for @healthTipFoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Eat regular meals'**
  String get healthTipFoodTitle;

  /// No description provided for @healthTipFoodDetail.
  ///
  /// In en, this message translates to:
  /// **'Have three meals a day with some vegetables, and choose drinks with less sugar.'**
  String get healthTipFoodDetail;

  /// No description provided for @healthTipWaterTitle.
  ///
  /// In en, this message translates to:
  /// **'Drink some water'**
  String get healthTipWaterTitle;

  /// No description provided for @healthTipWaterDetail.
  ///
  /// In en, this message translates to:
  /// **'Drink a glass of water every few hours, more on hot days, even if you do not feel thirsty.'**
  String get healthTipWaterDetail;

  /// No description provided for @watchTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart watch'**
  String get watchTitle;

  /// No description provided for @watchSync.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get watchSync;

  /// No description provided for @watchNoData.
  ///
  /// In en, this message translates to:
  /// **'Connected, but no heart rate or blood oxygen yet. Open your watch app (e.g. Mi Fitness) and sync it, then tap Sync now. New readings can take a few minutes to arrive.'**
  String get watchNoData;

  /// No description provided for @watchFrom.
  ///
  /// In en, this message translates to:
  /// **'From {app} · updated {time}'**
  String watchFrom(String app, String time);

  /// No description provided for @watchUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String watchUpdated(String time);

  /// No description provided for @watchHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart rate'**
  String get watchHeartRate;

  /// No description provided for @watchBpm.
  ///
  /// In en, this message translates to:
  /// **'{bpm} bpm'**
  String watchBpm(String bpm);

  /// No description provided for @watchMeasuredAt.
  ///
  /// In en, this message translates to:
  /// **'at {time}'**
  String watchMeasuredAt(String time);

  /// No description provided for @watchResting.
  ///
  /// In en, this message translates to:
  /// **'Resting'**
  String get watchResting;

  /// No description provided for @watchRangeToday.
  ///
  /// In en, this message translates to:
  /// **'Today {low}–{high} bpm'**
  String watchRangeToday(String low, String high);

  /// No description provided for @watchOxygen.
  ///
  /// In en, this message translates to:
  /// **'Blood oxygen'**
  String get watchOxygen;

  /// No description provided for @watchPercent.
  ///
  /// In en, this message translates to:
  /// **'{value} %'**
  String watchPercent(String value);

  /// No description provided for @watchSleepStages.
  ///
  /// In en, this message translates to:
  /// **'Last night'**
  String get watchSleepStages;

  /// No description provided for @watchStageDeep.
  ///
  /// In en, this message translates to:
  /// **'Deep'**
  String get watchStageDeep;

  /// No description provided for @watchStageLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get watchStageLight;

  /// No description provided for @watchStageRem.
  ///
  /// In en, this message translates to:
  /// **'REM'**
  String get watchStageRem;

  /// No description provided for @watchStageAwake.
  ///
  /// In en, this message translates to:
  /// **'Awake'**
  String get watchStageAwake;

  /// No description provided for @watchHeartHigh.
  ///
  /// In en, this message translates to:
  /// **'Higher than usual. Rest, and call a doctor if you feel unwell.'**
  String get watchHeartHigh;

  /// No description provided for @watchHeartLow.
  ///
  /// In en, this message translates to:
  /// **'Lower than usual. Call a doctor if you feel dizzy or weak.'**
  String get watchHeartLow;

  /// No description provided for @watchOxygenLow.
  ///
  /// In en, this message translates to:
  /// **'Low. Sit up, breathe slowly, and call a doctor if it stays below 94 %.'**
  String get watchOxygenLow;

  /// No description provided for @highHeartRateTitle.
  ///
  /// In en, this message translates to:
  /// **'Your heart rate is very high: {bpm} bpm'**
  String highHeartRateTitle(int bpm);

  /// No description provided for @highHeartRateBody.
  ///
  /// In en, this message translates to:
  /// **'Sit down and rest. Your family has been told. If you feel chest pain, dizziness or shortness of breath, press SOS or call 999.'**
  String get highHeartRateBody;

  /// No description provided for @caregiverAlertHighHeartRate.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s watch measured a very high heart rate ({bpm})'**
  String caregiverAlertHighHeartRate(String name, String bpm);

  /// No description provided for @lowBloodOxygenTitle.
  ///
  /// In en, this message translates to:
  /// **'Your blood oxygen is low: {value}%'**
  String lowBloodOxygenTitle(int value);

  /// No description provided for @lowBloodOxygenBody.
  ///
  /// In en, this message translates to:
  /// **'Sit up and breathe slowly. Your family has been told. If you feel breathless or confused, press SOS or call 999.'**
  String get lowBloodOxygenBody;

  /// No description provided for @caregiverAlertLowOxygen.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s watch measured low blood oxygen ({value})'**
  String caregiverAlertLowOxygen(String name, String value);

  /// No description provided for @watchAlertsSwitch.
  ///
  /// In en, this message translates to:
  /// **'Tell my family about worrying readings'**
  String get watchAlertsSwitch;

  /// No description provided for @watchAlertsSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'A heart rate of 130 bpm or more, or blood oxygen of 90% or less.'**
  String get watchAlertsSwitchHint;

  /// No description provided for @watchReadingFrom.
  ///
  /// In en, this message translates to:
  /// **'From your watch at {time}'**
  String watchReadingFrom(String time);

  /// No description provided for @healthBloodOxygen.
  ///
  /// In en, this message translates to:
  /// **'Blood oxygen'**
  String get healthBloodOxygen;

  /// No description provided for @askHealthReadingVoice.
  ///
  /// In en, this message translates to:
  /// **'Which reading, and what is the number? For example: my blood pressure is 130 over 85.'**
  String get askHealthReadingVoice;

  /// No description provided for @askSleepHoursVoice.
  ///
  /// In en, this message translates to:
  /// **'How many hours did you sleep?'**
  String get askSleepHoursVoice;

  /// No description provided for @askMessageTextVoice.
  ///
  /// In en, this message translates to:
  /// **'What should the message say?'**
  String get askMessageTextVoice;

  /// No description provided for @readingSavedVoice.
  ///
  /// In en, this message translates to:
  /// **'Saved your {reading}: {value}.'**
  String readingSavedVoice(String reading, String value);

  /// No description provided for @sleepSavedVoice.
  ///
  /// In en, this message translates to:
  /// **'Saved {hours} hours of sleep for last night.'**
  String sleepSavedVoice(String hours);

  /// No description provided for @sleepNotSavedVoice.
  ///
  /// In en, this message translates to:
  /// **'I could not save that sleep. Please add it on the Health page.'**
  String get sleepNotSavedVoice;

  /// No description provided for @openingHealth.
  ///
  /// In en, this message translates to:
  /// **'Opening your health page.'**
  String get openingHealth;

  /// No description provided for @checkInDoneVoice.
  ///
  /// In en, this message translates to:
  /// **'Thank you. Your family knows you are OK today.'**
  String get checkInDoneVoice;

  /// No description provided for @reminderDoneVoice.
  ///
  /// In en, this message translates to:
  /// **'Well done. {title} is marked done.'**
  String reminderDoneVoice(String title);

  /// No description provided for @noReminderDueVoice.
  ///
  /// In en, this message translates to:
  /// **'No reminder is waiting for you right now.'**
  String get noReminderDueVoice;

  /// No description provided for @emergencyResolvedVoice.
  ///
  /// In en, this message translates to:
  /// **'Glad you are safe. The emergency is over and your family can see it.'**
  String get emergencyResolvedVoice;

  /// No description provided for @messageSentVoice.
  ///
  /// In en, this message translates to:
  /// **'Message sent to {names}.'**
  String messageSentVoice(String names);

  /// No description provided for @noOneToMessageVoice.
  ///
  /// In en, this message translates to:
  /// **'You are not linked with any family member yet, so there is no one to message.'**
  String get noOneToMessageVoice;

  /// No description provided for @whoToMessageVoice.
  ///
  /// In en, this message translates to:
  /// **'Who should I send it to?'**
  String get whoToMessageVoice;

  /// No description provided for @messageRecipientNotFoundVoice.
  ///
  /// In en, this message translates to:
  /// **'I could not find {name} among your family.'**
  String messageRecipientNotFoundVoice(String name);

  /// No description provided for @messageNotSentVoice.
  ///
  /// In en, this message translates to:
  /// **'The message could not be sent. Please check the internet and try again.'**
  String get messageNotSentVoice;

  /// No description provided for @healthSummarySteps.
  ///
  /// In en, this message translates to:
  /// **'You have walked {steps} steps today.'**
  String healthSummarySteps(String steps);

  /// No description provided for @healthSummarySleep.
  ///
  /// In en, this message translates to:
  /// **'Last night you slept {hours} hours {minutes} minutes.'**
  String healthSummarySleep(String hours, String minutes);

  /// No description provided for @healthSummaryReading.
  ///
  /// In en, this message translates to:
  /// **'Your last {reading} was {value}, on {when}.'**
  String healthSummaryReading(String reading, String value, String when);

  /// No description provided for @healthSummaryWatch.
  ///
  /// In en, this message translates to:
  /// **'Your watch heart rate was {bpm} at {time}.'**
  String healthSummaryWatch(String bpm, String time);

  /// No description provided for @healthSummaryNothing.
  ///
  /// In en, this message translates to:
  /// **'I have no health records for you yet. You can tell me a reading, like: my blood pressure is 130 over 85.'**
  String get healthSummaryNothing;

  /// No description provided for @confirmLogReading.
  ///
  /// In en, this message translates to:
  /// **'Save your {reading}: {value}?'**
  String confirmLogReading(String reading, String value);

  /// No description provided for @confirmLogReadingPlain.
  ///
  /// In en, this message translates to:
  /// **'Save your health reading?'**
  String get confirmLogReadingPlain;

  /// No description provided for @confirmLogSleep.
  ///
  /// In en, this message translates to:
  /// **'Save {hours} hours of sleep for last night?'**
  String confirmLogSleep(String hours);

  /// No description provided for @confirmLogSleepPlain.
  ///
  /// In en, this message translates to:
  /// **'Save your sleep for last night?'**
  String get confirmLogSleepPlain;

  /// No description provided for @confirmHealthSummary.
  ///
  /// In en, this message translates to:
  /// **'Tell you about your health today?'**
  String get confirmHealthSummary;

  /// No description provided for @confirmOpenHealth.
  ///
  /// In en, this message translates to:
  /// **'Open your health page?'**
  String get confirmOpenHealth;

  /// No description provided for @confirmCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check in that you are OK today?'**
  String get confirmCheckIn;

  /// No description provided for @confirmReminderDone.
  ///
  /// In en, this message translates to:
  /// **'Mark your reminder as done?'**
  String get confirmReminderDone;

  /// No description provided for @confirmDailyPlan.
  ///
  /// In en, this message translates to:
  /// **'Read your plan for today?'**
  String get confirmDailyPlan;

  /// No description provided for @confirmCancelEmergency.
  ///
  /// In en, this message translates to:
  /// **'Cancel the emergency because you are safe?'**
  String get confirmCancelEmergency;

  /// No description provided for @confirmSendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send \"{text}\" to your family?'**
  String confirmSendMessage(String text);

  /// No description provided for @confirmSendMessageTo.
  ///
  /// In en, this message translates to:
  /// **'Send \"{text}\" to {name}?'**
  String confirmSendMessageTo(String text, String name);

  /// No description provided for @confirmSendMessagePlain.
  ///
  /// In en, this message translates to:
  /// **'Send a message to your family?'**
  String get confirmSendMessagePlain;

  /// No description provided for @hcAllowReadings.
  ///
  /// In en, this message translates to:
  /// **'Steps and sleep are connected. Allow heart rate and blood oxygen too, to see them here and alert your family about worrying readings.'**
  String get hcAllowReadings;

  /// No description provided for @callSwitchingToPhone.
  ///
  /// In en, this message translates to:
  /// **'Not answered. Calling by phone now…'**
  String get callSwitchingToPhone;

  /// No description provided for @appointmentGoingButton.
  ///
  /// In en, this message translates to:
  /// **'OK, I\'m going'**
  String get appointmentGoingButton;

  /// No description provided for @appointmentLaterButton.
  ///
  /// In en, this message translates to:
  /// **'Remind me in {minutes} min'**
  String appointmentLaterButton(int minutes);

  /// No description provided for @callPhoneFailed.
  ///
  /// In en, this message translates to:
  /// **'The phone app did not open. Please call {number}.'**
  String callPhoneFailed(String number);

  /// No description provided for @callPhoneTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get callPhoneTryAgain;

  /// No description provided for @callSwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not switch. Please check the internet and try again.'**
  String get callSwitchFailed;

  /// No description provided for @checkAnswerSending.
  ///
  /// In en, this message translates to:
  /// **'Sending your answer…'**
  String get checkAnswerSending;

  /// No description provided for @checkAnswerFailed.
  ///
  /// In en, this message translates to:
  /// **'Your answer was not sent. Please check the internet and try again.'**
  String get checkAnswerFailed;

  /// No description provided for @checkAnswerRetry.
  ///
  /// In en, this message translates to:
  /// **'Send again'**
  String get checkAnswerRetry;

  /// No description provided for @outingWaitingForLocation.
  ///
  /// In en, this message translates to:
  /// **'Finding your location to share with your family…'**
  String get outingWaitingForLocation;

  /// No description provided for @stepsFromEarlierSync.
  ///
  /// In en, this message translates to:
  /// **'From the last update at {time} (could not update now)'**
  String stepsFromEarlierSync(String time);

  /// No description provided for @reminderLate.
  ///
  /// In en, this message translates to:
  /// **'{time} late'**
  String reminderLate(String time);

  /// No description provided for @hoursLabel.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String hoursLabel(int hours);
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
