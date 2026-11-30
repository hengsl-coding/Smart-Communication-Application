// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'PulseChat';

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
  String get errorPhoneInUse =>
      'This phone number is already used by another PulseChat account. Each account needs its own number.';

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
  String get careChatButtonHint =>
      'Ask about caring for your family member or using PulseChat';

  @override
  String get careChatWelcome =>
      'Hi! Ask me about looking after your family member (for example falls, meals, medicines or scams) or how to use PulseChat. In an emergency, call 999.';

  @override
  String get careChatSuggestFalls => 'How can I prevent falls at home?';

  @override
  String get careChatSuggestSafeZone => 'How do Safe Zone alerts work?';

  @override
  String get careChatSuggestScams => 'What scams target older people?';

  @override
  String get careChatHint => 'Ask anything';

  @override
  String get careChatSend => 'Send';

  @override
  String get careChatThinking => 'Thinking...';

  @override
  String careChatContact(String name) {
    return 'Here is how to reach $name:';
  }

  @override
  String careChatOpenChat(String name) {
    return 'Chat with $name';
  }

  @override
  String get careSetSpeechRate => 'Speaking speed';

  @override
  String get careSetTextSize => 'Text size';

  @override
  String careSetEmergencyAlerts(String name) {
    return '$name\'s emergency alerts';
  }

  @override
  String careSetSafeZoneAlerts(String name) {
    return '$name\'s Safe-Zone alerts';
  }

  @override
  String get careValueOn => 'on';

  @override
  String get careValueOff => 'off';

  @override
  String careSettingDone(String setting, String value) {
    return 'Done: $setting is now $value.';
  }

  @override
  String careSettingFailed(String setting) {
    return 'Sorry, I could not change $setting. You can change it in Settings.';
  }

  @override
  String careSettingConfirmOff(String setting, String name) {
    return 'Turn off $setting? You would not be told if something happens to $name.';
  }

  @override
  String get careSettingTurnOff => 'Turn off';

  @override
  String get careSettingUndo => 'Undo';

  @override
  String careChatVideoCall(String name) {
    return 'Video call $name';
  }

  @override
  String careDoingCall(String name) {
    return 'Calling $name...';
  }

  @override
  String careDoingVideoCall(String name) {
    return 'Starting a video call with $name...';
  }

  @override
  String careDoingChat(String name) {
    return 'Opening your chat with $name...';
  }

  @override
  String careDoingReport(String name) {
    return 'Opening $name\'s report...';
  }

  @override
  String careDoingDetails(String name) {
    return 'Opening $name\'s alerts and details...';
  }

  @override
  String careDoingAskOk(String name) {
    return 'Asking $name: Are you OK?';
  }

  @override
  String get careAssistantActsSwitch => 'Let it do what I ask';

  @override
  String get careAssistantActsHint =>
      'Call, video call, open chats and reports when you ask clearly. Off: it shows buttons instead.';

  @override
  String get careAssistantAloudSwitch => 'Read answers aloud';

  @override
  String careChatOpenReport(String name) {
    return 'Open $name\'s report';
  }

  @override
  String careChatOpenDetails(String name) {
    return '$name: alerts and details';
  }

  @override
  String get careChatListening => 'Listening... ask your question';

  @override
  String get careChatFailed => 'Sorry, I could not answer just now.';

  @override
  String get careChatRetry => 'Try again';

  @override
  String get careChatClear => 'Clear the chat';

  @override
  String get careChatUnavailable =>
      'The AI Assistant is not available right now.';

  @override
  String get contactAccountDeleted => 'Deleted their PulseChat account';

  @override
  String get linkErrorNotCaregiver =>
      'That account is not a caregiver account.';

  @override
  String get linkErrorNotAllowed =>
      'PulseChat could not do this right now. Please update the app, or try again later.';

  @override
  String get inviteButton => 'Invite to connect';

  @override
  String get inviteNotNow => 'Not now';

  @override
  String get inviteCancel => 'Cancel invitation';

  @override
  String get inviteSentBadge => 'Invitation sent';

  @override
  String inviteOffer(String name) {
    return '$name uses PulseChat as a caregiver. Invite them to connect: once they accept, they get your safety alerts and can chat and call you in the app.';
  }

  @override
  String inviteSentNote(String name) {
    return 'Invitation sent to $name. They will be connected once they accept it in their app.';
  }

  @override
  String inviteSent(String name) {
    return 'Invitation sent to $name';
  }

  @override
  String inviteAskTitle(String name) {
    return 'Invite $name to connect?';
  }

  @override
  String inviteAskBody(String name) {
    return '$name uses PulseChat as a caregiver. Once they accept, they get your safety alerts and can chat and call you in the app. You can remove them at any time.';
  }

  @override
  String get invitationsTitle => 'Invitations';

  @override
  String careInvitedYou(String name) {
    return '$name wants you as their caregiver';
  }

  @override
  String get invitationDetail =>
      'Accept to get their safety alerts, and to chat and call in the app.';

  @override
  String get invitationAccept => 'Accept';

  @override
  String get invitationDecline => 'Decline';

  @override
  String invitationAccepted(String name) {
    return 'You are now connected with $name';
  }

  @override
  String get invitationFailed =>
      'Could not answer the invitation. Please try again.';

  @override
  String get contactAccountMissing => 'Account not found';

  @override
  String contactAccountMissingNote(String name) {
    return '$name\'s PulseChat account can no longer be found, so they may have deleted it. If so, remove the link below; you can still phone them.';
  }

  @override
  String contactAccountDeletedNote(String name) {
    return '$name deleted their PulseChat account, so chats, app calls and alerts to them have stopped. You can still phone them, or remove this contact.';
  }

  @override
  String careAccountDeleted(String name) {
    return '$name deleted their PulseChat account and is no longer linked.';
  }

  @override
  String get careDismiss => 'OK';

  @override
  String get careNavHome => 'Home';

  @override
  String get careNavAlerts => 'Alerts';

  @override
  String get careAllWell => 'Everyone is OK';

  @override
  String careAlertsNeedYou(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count alerts need you',
      one: '1 alert needs you',
    );
    return '$_temp0';
  }

  @override
  String get careTapToSee => 'Tap to see';

  @override
  String get careNeedsAttention => 'Needs your attention';

  @override
  String get careCall => 'Call';

  @override
  String get careChat => 'Chat';

  @override
  String get careDetails => 'Details';

  @override
  String get careReportsTitle => 'Reports';

  @override
  String careAlertsFor(String name) {
    return 'Alerts for $name';
  }

  @override
  String get careAlertSettings => 'Which alerts you get';

  @override
  String careNotSharing(String name) {
    return '$name has not shared their well-being with you.';
  }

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

  @override
  String get remindersTitle => 'Reminders';

  @override
  String get addReminder => 'Add reminder';

  @override
  String get editReminder => 'Edit reminder';

  @override
  String get noReminders =>
      'No reminders yet. Tap \"Add reminder\" to create one.';

  @override
  String get categoryMedication => 'Medication';

  @override
  String get categoryAppointment => 'Appointment';

  @override
  String get categoryDailyTask => 'Daily task';

  @override
  String get reminderTitleLabel => 'What should I remind you about?';

  @override
  String get reminderTitleHint => 'e.g. Blood pressure pill';

  @override
  String get reminderDetailsLabel => 'Details (optional)';

  @override
  String get reminderDetailsHint => 'e.g. 1 tablet after breakfast';

  @override
  String get reminderDateLabel => 'Date';

  @override
  String get reminderTimeLabel => 'Time';

  @override
  String get repeatLabel => 'Repeat';

  @override
  String get repeatOnce => 'Once';

  @override
  String get repeatNone => 'Don\'t repeat';

  @override
  String repeatWeeklyOn(Object weekday) {
    return 'Every week on $weekday';
  }

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarPrevMonth => 'Previous month';

  @override
  String get calendarNextMonth => 'Next month';

  @override
  String get calendarTurnedOff => 'Turned off';

  @override
  String get routineWhat => 'What is it?';

  @override
  String get routineFood => 'Food';

  @override
  String get routineOther => 'Other';

  @override
  String get routineFoodNote =>
      'When it rings, you will be asked for a photo of your meal. Gemini AI adds the calories to your Health tab.';

  @override
  String get upcomingTitle => 'Coming up';

  @override
  String get nextAppointmentTitle => 'Next appointment';

  @override
  String get taskDetailsHint => 'e.g. In the park with Mei Ling';

  @override
  String get calendarTapHint => 'Tap a day to add an appointment.';

  @override
  String get calendarTapAdd => 'add an appointment';

  @override
  String get addChooserTitle => 'What would you like to add?';

  @override
  String get appointmentHint =>
      'Seeing the doctor, meeting friends, or anything on a certain day.';

  @override
  String get newRoutineTitle => 'New daily task';

  @override
  String get newAppointmentTitle => 'New appointment';

  @override
  String get appointmentTitleHint => 'e.g. See Dr Lim';

  @override
  String get appointmentNotesLabel => 'Where, and notes';

  @override
  String get appointmentNotesHint => 'e.g. Klinik Kesihatan Cheras, bring IC';

  @override
  String get calendarTitle => 'Appointments';

  @override
  String get appointmentAdd => 'Add appointment';

  @override
  String get routineTitle => 'Daily routine';

  @override
  String get routineHint =>
      'Medicine, meals, sleep time and anything else you do every day.';

  @override
  String routineProgress(int done, int total) {
    return 'Today: $done of $total done';
  }

  @override
  String get routineEmpty =>
      'Nothing in your routine yet. Add medicine, meals, sleep time or anything else.';

  @override
  String get routineAdd => 'Add to daily routine';

  @override
  String get routineMedicine => 'Take medicine';

  @override
  String get routineBreakfast => 'Breakfast';

  @override
  String get routineLunch => 'Lunch';

  @override
  String get routineDinner => 'Dinner';

  @override
  String get routineWalk => 'Go for a walk';

  @override
  String get routineSleep => 'Sleep time';

  @override
  String get mealPhotoButton => 'Take a photo of my meal';

  @override
  String get mealPhotoAsk => 'Take a photo of your meal?';

  @override
  String get mealPhotoAskBody =>
      'Gemini AI will work out the calories and add them to your Health tab.';

  @override
  String get mealPhotoLater => 'Not now';

  @override
  String get mealPhotoNotify => 'Open to take a photo of your meal';

  @override
  String calendarDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders',
      one: '1 reminder',
      zero: 'no reminders',
    );
    return '$_temp0';
  }

  @override
  String get repeatDaily => 'Every day';

  @override
  String get repeatWeekly => 'Every week';

  @override
  String get snoozeLabel => 'Snooze for';

  @override
  String minutesLabel(int minutes) {
    return '$minutes min';
  }

  @override
  String get readAloudSwitch => 'Read aloud when it rings';

  @override
  String get alarmSwitch => 'Ring like an alarm';

  @override
  String get alarmHint =>
      'Full screen with the alarm sound, even when the phone is on silent. Rings for 1 minute until you answer.';

  @override
  String get readAloudHint => 'The reminder is spoken when you open it.';

  @override
  String scheduleOnce(String date, String time) {
    return 'Once on $date at $time';
  }

  @override
  String scheduleDaily(String time) {
    return 'Every day at $time';
  }

  @override
  String scheduleWeekly(String weekday, String time) {
    return 'Every $weekday at $time';
  }

  @override
  String get nextReminderTitle => 'Next reminder';

  @override
  String nextAt(String when) {
    return 'Next: $when';
  }

  @override
  String todayAt(String time) {
    return 'Today, $time';
  }

  @override
  String tomorrowAt(String time) {
    return 'Tomorrow, $time';
  }

  @override
  String get reminderFinished => 'Finished';

  @override
  String get dueNowTitle => 'Due now';

  @override
  String get takenButton => 'Taken';

  @override
  String get completedButton => 'Done';

  @override
  String snoozeButton(int minutes) {
    return 'Snooze $minutes min';
  }

  @override
  String get readAloudButton => 'Read aloud';

  @override
  String get replayButton => 'Replay';

  @override
  String get stopButton => 'Stop';

  @override
  String get closeButton => 'Close';

  @override
  String get reminderSaved => 'Reminder saved successfully.';

  @override
  String get reminderUpdated => 'Reminder updated successfully.';

  @override
  String get reminderDeleted => 'Reminder deleted successfully.';

  @override
  String get reminderSnoozed => 'Reminder snoozed successfully.';

  @override
  String get markedTaken => 'Marked as taken.';

  @override
  String get markedDone => 'Marked as done.';

  @override
  String get reminderScheduleFailed =>
      'Unable to schedule the reminder. Please try again.';

  @override
  String get reminderNotFound => 'This reminder is no longer available.';

  @override
  String get errorPastDateTime =>
      'Please choose a date and time in the future.';

  @override
  String get deleteReminderTitle => 'Delete reminder?';

  @override
  String deleteReminderBody(String title) {
    return '\"$title\" and its future notifications will be deleted.';
  }

  @override
  String get deleteButton => 'Delete';

  @override
  String get notificationsOffBanner =>
      'Notifications are turned off. Reminders will only appear inside the app.';

  @override
  String get allowNotificationsButton => 'Allow notifications';

  @override
  String get reminderActiveLabel => 'Reminder on';

  @override
  String get reminderOffBadge => 'Off';

  @override
  String get statusTaken => 'Taken';

  @override
  String get statusCompleted => 'Done';

  @override
  String statusSnoozedUntil(String time) {
    return 'Snoozed until $time';
  }

  @override
  String get statusPending => 'Not done yet';

  @override
  String reminderSpeech(String category, String title, String time) {
    return '$category reminder: $title, at $time.';
  }

  @override
  String get voiceSettingsTitle => 'Voice assistance';

  @override
  String get speechRateLabel => 'Speaking speed';

  @override
  String get speechRateSlow => 'Slow';

  @override
  String get speechRateNormal => 'Normal';

  @override
  String get speechRateFast => 'Fast';

  @override
  String get autoReadSwitch => 'Automatic reading';

  @override
  String get autoReadHint => 'Speak reminders and alerts automatically';

  @override
  String get testVoiceButton => 'Test voice';

  @override
  String get testVoicePhrase => 'Hello. I am your voice assistant.';

  @override
  String get speakingNow => 'Speaking…';

  @override
  String get voiceUnavailable =>
      'Voice Assistance is currently unavailable. The information remains available on screen.';

  @override
  String get speechRateUpdated => 'Speech rate updated successfully.';

  @override
  String get readNameButton => 'Read name';

  @override
  String contactSpeech(String name, String relationship) {
    return '$name, your $relationship.';
  }

  @override
  String get safeZoneIntroTitle => 'Set up a Safe Zone?';

  @override
  String get safeZoneIntroBody =>
      'A Safe Zone is an area such as your home. The app can warn you when you leave it. You can also do this later.';

  @override
  String get setUpSafeZoneButton => 'Set up Safe Zone';

  @override
  String get skipForNowButton => 'Skip for now';

  @override
  String get editSafeZoneButton => 'Edit Safe Zone';

  @override
  String get noSafeZone => 'No Safe Zone has been set up yet.';

  @override
  String get safeZoneNameLabel => 'Name of this place';

  @override
  String get safeZoneDefaultName => 'Home';

  @override
  String get safeZoneRadiusLabel => 'Size of the area';

  @override
  String get safeZoneCentreLabel => 'Centre of the area';

  @override
  String get useCurrentLocationButton => 'Use my current location';

  @override
  String centreSetAt(String time, int accuracy) {
    return 'Set to your location at $time (±$accuracy m)';
  }

  @override
  String get centreAlreadySet =>
      'Centre already set. Tap the button to move it to where you are now.';

  @override
  String get centreNotSet => 'Not set yet';

  @override
  String get errorLocationRequired =>
      'Please set the centre using your current location.';

  @override
  String get startMonitoringSwitch => 'Start monitoring now';

  @override
  String get safeZoneSaved => 'Safe Zone saved successfully.';

  @override
  String get monitoringSwitch => 'Safe-Zone monitoring';

  @override
  String get monitoringOnHint =>
      'Checking your location every 15 seconds, also while you use other apps. It stops if you close the app from the recent-apps list.';

  @override
  String get monitoringOffHint => 'Monitoring is off';

  @override
  String statusInside(String name) {
    return 'You are inside $name';
  }

  @override
  String statusLeaving(String name) {
    return 'You may be leaving $name. Checking…';
  }

  @override
  String statusOutside(String name) {
    return 'You are outside $name';
  }

  @override
  String get statusWaiting => 'Waiting for your location…';

  @override
  String mapStatusInside(Object name) {
    return 'Inside $name';
  }

  @override
  String mapStatusLeaving(Object name) {
    return 'Leaving $name?';
  }

  @override
  String mapStatusOutside(Object name) {
    return 'Outside $name';
  }

  @override
  String get mapStatusChecking => 'Checking…';

  @override
  String get mapStatusOff => 'Not watching';

  @override
  String get mapShowAll => 'Show everything on the map';

  @override
  String zoneFromHome(Object distance, Object name) {
    return '$distance from $name';
  }

  @override
  String zoneCheckedAt(Object time) {
    return 'Checked $time';
  }

  @override
  String zoneSizeOf(Object size) {
    return 'Zone size $size';
  }

  @override
  String get safePlacesTitle => 'Safe places';

  @override
  String get safePlaceMain => 'Main safe zone';

  @override
  String get pickerTitle => 'Where is this place?';

  @override
  String get addPlaceTitle => 'Add a safe place';

  @override
  String get pickerSearchLabel => 'Search an address or place';

  @override
  String get pickerSearchHint => 'e.g. Klinik Kesihatan Setapak';

  @override
  String get pickerSearchButton => 'Search';

  @override
  String get pickerNothingFound =>
      'Nothing found. Try another name, or tap the map.';

  @override
  String get pickerTapHint =>
      'Or tap the map to put the pin where the place is.';

  @override
  String get pickerHere => 'Where I am now';

  @override
  String get pickerNothingYet => 'No place chosen yet';

  @override
  String get pickerUse => 'Use this place';

  @override
  String get placeWhereLabel => 'Where';

  @override
  String get placeChooseButton => 'Search or choose on the map';

  @override
  String get placeHereOption => 'Where I am now';

  @override
  String centreChosen(Object place) {
    return 'Set to: $place';
  }

  @override
  String get outingShopping => 'Buying things';

  @override
  String get outingMeal => 'Eating with friends or family';

  @override
  String get outingClinic => 'At the clinic or hospital';

  @override
  String get outingExercise => 'Exercise or a walk';

  @override
  String get outingVisiting => 'Visiting family or friends';

  @override
  String get outingPrayer => 'At the mosque, temple or church';

  @override
  String get outingOther => 'Out for something else';

  @override
  String get outingTitle => 'Going out?';

  @override
  String get outingHint =>
      'Tell your family what you are doing. They will see where you are until you are back, so they do not worry.';

  @override
  String get outingForLabel => 'For about';

  @override
  String outingHours(int hours) {
    return '$hours h';
  }

  @override
  String get outingStart => 'Tell my family';

  @override
  String outingNow(Object what) {
    return 'You told your family: $what';
  }

  @override
  String outingUntil(Object time) {
    return 'Until $time';
  }

  @override
  String get outingSharing =>
      'Your family can see where you are until you are back.';

  @override
  String get outingBack => 'I\'m back';

  @override
  String get outingExtend => '1 more hour';

  @override
  String zoneAtPlace(Object name) {
    return 'At your safe place: $name';
  }

  @override
  String zoneNearest(String name, String distance) {
    return 'Nearest safe place: $name, $distance away';
  }

  @override
  String get zoneLocationLabel => 'Your location';

  @override
  String zoneAccuracy(Object metres) {
    return 'accurate to about $metres m';
  }

  @override
  String get zoneCopyLocation => 'Copy location';

  @override
  String get zoneLocationCopied => 'Location copied';

  @override
  String caregiverOutNow(Object name, Object what) {
    return '$name is out: $what';
  }

  @override
  String caregiverOutDetail(Object until, Object updated) {
    return 'Until $until · updated $updated';
  }

  @override
  String caregiverAlertSafeZoneOuting(Object name, Object what) {
    return '$name left the Safe Zone: $what';
  }

  @override
  String distanceFromCentre(String distance) {
    return 'About $distance from the centre';
  }

  @override
  String lastChecked(String time) {
    return 'Last checked: $time';
  }

  @override
  String get checkNowButton => 'Check now';

  @override
  String get locationPermissionRequired =>
      'Location permission is required to use Safe-Zone Monitoring.';

  @override
  String get locationServiceOff =>
      'Location is turned off on this phone. Please turn it on.';

  @override
  String get locationUnavailable =>
      'Your current location cannot be detected. Please try again.';

  @override
  String get locationInaccurate =>
      'Your location is not accurate enough yet. Moving near a window or outdoors can help.';

  @override
  String get openSettingsButton => 'Open settings';

  @override
  String get grantPermissionButton => 'Grant permission';

  @override
  String get safeZoneExitWarning =>
      'Warning. You have moved outside your configured Safe Zone.';

  @override
  String safeZoneAlertTitle(String name) {
    return 'You have left $name';
  }

  @override
  String get caregiverAlertsPending =>
      'Caregiver alerts will be sent once a caregiver account is linked (needs cloud sync).';

  @override
  String get safeZoneHistoryTitle => 'Recent Safe-Zone alerts';

  @override
  String safeZoneExitAt(String when) {
    return 'Left the Safe Zone: $when';
  }

  @override
  String get emergencyActivatedMessage => 'Emergency response activated.';

  @override
  String get fallEmergencyActivatedMessage =>
      'Possible fall detected. Emergency response activated.';

  @override
  String get emergencyCancelledMessage => 'Emergency response cancelled.';

  @override
  String possibleFallPrompt(int seconds) {
    return 'Possible fall detected. Are you OK? Tap I am OK to cancel. Help will be requested in $seconds seconds.';
  }

  @override
  String get possibleFallTitle => 'Possible fall detected';

  @override
  String get possibleFallQuestion => 'Are you OK?';

  @override
  String get countdownSecondsLabel => 'seconds until help is requested';

  @override
  String get iAmOkButton => 'I am OK';

  @override
  String get sendHelpNowButton => 'Send Help Now';

  @override
  String get emergencyTitle => 'Emergency';

  @override
  String get emergencyProcessing => 'Recording your emergency…';

  @override
  String emergencyRecordedAt(String time) {
    return 'Emergency recorded at $time';
  }

  @override
  String get emergencyLocationSaved =>
      'Your location was saved with the emergency.';

  @override
  String get emergencyLocationUnavailable =>
      'Your location could not be found.';

  @override
  String get emergencyLocationPermissionMissing =>
      'Location permission is not granted, so no location was saved.';

  @override
  String get emergencyLocationServiceOff =>
      'Location is turned off, so no location was saved.';

  @override
  String emergencyCallPrompt(String name) {
    return 'Tap Call to phone $name.';
  }

  @override
  String get emergencyPrimaryContactTitle => 'Your primary emergency contact';

  @override
  String get emergencyOtherContactsTitle => 'Other emergency contacts';

  @override
  String get emergencyNoContact =>
      'No emergency contact is set up. Please call someone for help.';

  @override
  String get emergencyAlertNotSent =>
      'No caregiver app alert was sent: cloud alerts are not set up yet. Please call your contact.';

  @override
  String get stopAlarmButton => 'Stop alarm';

  @override
  String get imSafeNowButton => 'I am safe now';

  @override
  String get tileFallDetection => 'Fall detection';

  @override
  String get statusOn => 'On';

  @override
  String get statusOff => 'Off';

  @override
  String get fallDetectionTitle => 'Fall detection';

  @override
  String get fallDetectionSwitch => 'Detect possible falls';

  @override
  String get fallDetectionHint =>
      'Uses the phone\'s motion sensors, also while you use other apps (a notification shows it is on). It stops if you close the app from the recent-apps list. If a possible fall is detected, you have 15 seconds to answer before help is requested.';

  @override
  String get fallDetectionDisclaimer =>
      'This is a safety aid, not a medical device. It may miss some falls or react to other movements.';

  @override
  String get motionSensorsUnavailable =>
      'Motion sensors are not available on this phone.';

  @override
  String get motionCheckTitle => 'Motion check';

  @override
  String get motionCheckHint =>
      'Live sensor levels, used when calibrating fall detection.';

  @override
  String accelerationLevel(String value) {
    return 'Movement: $value m/s²';
  }

  @override
  String rotationLevel(String value) {
    return 'Rotation: $value rad/s';
  }

  @override
  String peakLevels(String acceleration, String rotation) {
    return 'Highest so far: $acceleration m/s², $rotation rad/s';
  }

  @override
  String get resetPeaksButton => 'Reset highest';

  @override
  String get turnOnToSeeLevels =>
      'Turn on fall detection to see the sensor levels.';

  @override
  String get commandNotUnderstood =>
      'Sorry, I did not understand. Please try again or choose an example.';

  @override
  String get commandFailed =>
      'Sorry, that could not be done. Please try again.';

  @override
  String get commandUnsupported => 'Sorry, that action is not supported.';

  @override
  String get commandIncomplete =>
      'The request was incomplete, so nothing was done.';

  @override
  String get askWhoToCall => 'Who do you want to call?';

  @override
  String get askWhichContactName => 'Which contact\'s name should I read?';

  @override
  String get askWhichMessage => 'Which message should I read?';

  @override
  String get askWhichNotification => 'Which notification should I read?';

  @override
  String get askWhichReminder => 'Which reminder should I read?';

  @override
  String get askSpeechRate => 'Should I speak slowly, at normal speed or fast?';

  @override
  String callingContact(String name) {
    return 'Calling $name.';
  }

  @override
  String contactNotFound(String name) {
    return 'I cannot find a contact called \"$name\".';
  }

  @override
  String get contactIdNotFound => 'That contact cannot be found.';

  @override
  String whichContact(String name) {
    return 'More than one contact matches \"$name\". Which one?';
  }

  @override
  String contactNameSpeech(String name, String relationship) {
    return '$name, your $relationship.';
  }

  @override
  String get openingContacts => 'Opening your contacts.';

  @override
  String get messageNotFound => 'That message cannot be found.';

  @override
  String get notificationNotFound => 'That notification cannot be found.';

  @override
  String get openingNewReminder =>
      'Opening a new reminder. Please check the details and tap Save.';

  @override
  String get openingReminders => 'Opening your reminders.';

  @override
  String get noRemindersFound => 'You have no reminders.';

  @override
  String get whichReminder => 'More than one reminder matches. Which one?';

  @override
  String get emergencyAlreadyActive =>
      'The emergency response is already active.';

  @override
  String get emergencyConfirmQuestion =>
      'Do you want to start the emergency response? Tap Yes or No.';

  @override
  String get emergencyRequestCancelled => 'Emergency request cancelled.';

  @override
  String get noSafeZoneSetUp => 'You have not set up a Safe Zone yet.';

  @override
  String get openingSafeZone => 'Opening your Safe Zone.';

  @override
  String get speechStopped => 'Stopped speaking.';

  @override
  String get nothingToReplay => 'There is nothing to repeat yet.';

  @override
  String get replayingSpeech => 'Repeating.';

  @override
  String speechRateChanged(String rate) {
    return 'Speaking speed changed to $rate.';
  }

  @override
  String get scamWarningAnnounced => 'Scam warning announced.';

  @override
  String get voiceCommandButton => 'Voice command';

  @override
  String get voiceAssistantTitle => 'Voice assistant';

  @override
  String get voiceSimulatorNote =>
      'Tap the microphone and say what you want to do, or type it below. The app only listens after you tap.';

  @override
  String get voiceCommandHint => 'What should I do for you?';

  @override
  String get sendCommandButton => 'Send';

  @override
  String get tryExamplesTitle => 'Try saying';

  @override
  String youSaid(String text) {
    return 'You said: \"$text\"';
  }

  @override
  String get yesGetHelpButton => 'Yes, get help';

  @override
  String get noCancelButton => 'No, cancel';

  @override
  String get integrationDetailsTitle => 'Integration details';

  @override
  String get requestFromAiLabel => 'Request from the AI subsystem';

  @override
  String get resultToAiLabel => 'Result returned';

  @override
  String get exampleCallDaughter => 'Call my daughter';

  @override
  String get exampleCheckSafeZone => 'Am I in my safe zone?';

  @override
  String get exampleCreateReminder => 'Remind me to take my medicine at 8 pm';

  @override
  String get exampleNextReminder => 'Read my next reminder';

  @override
  String get exampleSpeakSlower => 'Speak slower';

  @override
  String get exampleRepeat => 'Repeat that';

  @override
  String get exampleOpenContacts => 'Open my contacts';

  @override
  String get exampleHelp => 'Help me';

  @override
  String reminderNamedNotFound(String name) {
    return 'I cannot find a reminder called \"$name\".';
  }

  @override
  String get errorNetwork => 'No internet connection. Please try again.';

  @override
  String alertAcknowledgedBy(String name) {
    return 'Emergency alert acknowledged by $name.';
  }

  @override
  String get alertNoLinkedCaregivers =>
      'No linked caregiver account received this alert. Please call your contact.';

  @override
  String alertStatusPending(String name) {
    return 'Alert to $name is waiting to be delivered.';
  }

  @override
  String alertStatusSubmitted(String name) {
    return 'Alert delivered to $name\'s phone. Waiting for $name to acknowledge.';
  }

  @override
  String alertStatusFailed(String name) {
    return 'The alert to $name could not be delivered. Please call them.';
  }

  @override
  String alertStatusAcknowledged(String name) {
    return '$name has acknowledged your alert.';
  }

  @override
  String caregiverAlertEmergency(String name) {
    return '$name needs help (SOS)';
  }

  @override
  String caregiverAlertFall(String name) {
    return 'Possible fall: $name';
  }

  @override
  String caregiverAlertSafeZone(String name) {
    return '$name has left the Safe Zone';
  }

  @override
  String get caregiverAlertBody =>
      'Open the app to see the details and acknowledge the alert.';

  @override
  String get caregiverNeedsCloud =>
      'Caregiver features need cloud sync (Firebase), which is not set up in this version of the app.';

  @override
  String get pushNotRegistered =>
      'Notifications are off on this phone, so alerts only appear while the app is open.';

  @override
  String invitationText(String name, String relationship) {
    return '$name wants to link with you as their $relationship. You will receive their safety alerts.';
  }

  @override
  String get acceptButton => 'Accept';

  @override
  String get declineButton => 'Decline';

  @override
  String get safetyAlertsTitle => 'Safety alerts';

  @override
  String get noSafetyAlerts => 'No safety alerts.';

  @override
  String get linkedElderlyTitle => 'People you look after';

  @override
  String get noLinkedElderly =>
      'No one is linked yet. Tap “Link an elderly user” and enter the email they registered with.';

  @override
  String get acknowledgeButton => 'Acknowledge';

  @override
  String get alertAcknowledgedSnack =>
      'Alert acknowledged. Their app will show that you responded.';

  @override
  String acknowledgedAtLabel(String time) {
    return 'Acknowledged at $time';
  }

  @override
  String get alertMarkedSafe => 'They marked themselves as safe.';

  @override
  String get openLocationButton => 'Open location in Maps';

  @override
  String get noLocationLabel => 'Location not available';

  @override
  String get emergencyAlertsSwitch => 'Emergency alerts';

  @override
  String get safeZoneAlertsSwitch => 'Safe-Zone alerts';

  @override
  String get caregiverLinkedBadge => 'Caregiver app linked';

  @override
  String get invitationPendingBadge => 'Invitation pending';

  @override
  String get linkCaregiverButton => 'Link caregiver account';

  @override
  String linkCaregiverIntro(String name) {
    return '$name needs a caregiver account in this app. Enter the email address they registered with. They will be asked to accept.';
  }

  @override
  String get linkCaregiverPrivacy =>
      'Once they accept, they receive your emergency and Safe-Zone alerts, including your location at that moment. You can remove the link at any time.';

  @override
  String get caregiverEmailLabel => 'Caregiver\'s email';

  @override
  String get sendInvitationButton => 'Send invitation';

  @override
  String get invitationSent => 'Invitation sent. Waiting for them to accept.';

  @override
  String get revokeLinkButton => 'Remove caregiver link';

  @override
  String revokeLinkConfirm(String name) {
    return '$name will no longer receive your safety alerts. They stay in your contacts for calling.';
  }

  @override
  String get linkRevoked => 'Caregiver link removed.';

  @override
  String get linkErrorNotFound => 'No account uses that email address.';

  @override
  String get linkErrorOwnAccount => 'You cannot link your own account.';

  @override
  String get linkErrorAlreadyLinked =>
      'You are already linked, or a request is waiting for approval.';

  @override
  String get linkErrorUnavailable =>
      'Could not do that. Please check the internet connection and try again.';

  @override
  String get linkErrorNotElderly =>
      'That account is not an elderly user\'s account.';

  @override
  String get linkElderlyButton => 'Link an elderly user';

  @override
  String get linkElderlyIntro =>
      'Enter the email address the elderly person registered with in this app, your phone number and how you are related to them. They will be asked to approve.';

  @override
  String get elderlyEmailLabel => 'Their email';

  @override
  String get yourPhoneLabel => 'Your phone number';

  @override
  String get yourRelationshipLabel => 'You are their';

  @override
  String get sendRequestButton => 'Send request';

  @override
  String get requestSent => 'Request sent. Waiting for them to approve.';

  @override
  String get linkElderlyPrivacy =>
      'Once they approve, you receive their emergency and Safe-Zone alerts, including their location at that moment, and you can message each other. They can remove the link at any time.';

  @override
  String get pendingRequestsTitle => 'Waiting for approval';

  @override
  String pendingRequestText(String name) {
    return '$name has not approved your request yet. Ask them to open Contacts in their app.';
  }

  @override
  String get linkRequestsTitle => 'Link requests';

  @override
  String linkRequestText(String name, String relationship) {
    return '$name wants to be linked as your $relationship. They will receive your safety alerts and can message you.';
  }

  @override
  String get approveButton => 'Approve';

  @override
  String requestApproved(String name) {
    return '$name is now linked and added to your contacts.';
  }

  @override
  String get requestDeclined => 'Request declined.';

  @override
  String get cloudSyncOn =>
      'Cloud sync is on. Your records are backed up to your account.';

  @override
  String get cloudSyncOff => 'On-device mode. Records stay on this phone only.';

  @override
  String linkedAsRelationship(String relationship) {
    return 'You are their $relationship';
  }

  @override
  String get calibrationTitle => 'Calibration trials';

  @override
  String get calibrationIntro =>
      'For development testers only. Choose the set, activity and phone placement, tap Record, then perform the movement. Keep the phone model and placement the same across trials. Elderly participants must not perform simulated falls.';

  @override
  String get copyCsvButton => 'Copy all trials as CSV';

  @override
  String get csvCopied =>
      'Trials copied as CSV. Paste them into a spreadsheet.';

  @override
  String get trialSetCalibration => 'Calibration set';

  @override
  String get trialSetValidation => 'Validation set';

  @override
  String get trialActivityLabel => 'Activity';

  @override
  String get trialPlacementLabel => 'Phone placement';

  @override
  String recordTrialButton(int seconds) {
    return 'Record trial ($seconds s)';
  }

  @override
  String trialRecording(int seconds) {
    return 'Recording… perform the movement now ($seconds)';
  }

  @override
  String get trialDetected => 'Possible fall detected';

  @override
  String get trialNotDetected => 'No fall detected';

  @override
  String trialPeaks(String acceleration, String rotation) {
    return 'Peak $acceleration m/s², $rotation rad/s';
  }

  @override
  String get trialHistoryTitle => 'Recorded trials';

  @override
  String summaryDetection(int detected, int total, String rate) {
    return 'Falls detected: $detected/$total ($rate) — target at least 90%';
  }

  @override
  String summaryFalseAlarms(int alarms, int total, String rate) {
    return 'False alarms: $alarms/$total ($rate) — target at most 10%';
  }

  @override
  String summaryTrialCount(int falls, int minFalls, int normal, int minNormal) {
    return 'Trials: $falls/$minFalls falls, $normal/$minNormal normal activities';
  }

  @override
  String get activityWalking => 'Walking';

  @override
  String get activitySittingDown => 'Sitting down';

  @override
  String get activityStandingUp => 'Standing up';

  @override
  String get activityLyingDown => 'Lying down';

  @override
  String get activityPhoneMoved => 'Moving the phone';

  @override
  String get activityPhonePutDown => 'Putting the phone down';

  @override
  String get activityFallForward => 'Simulated fall (forward)';

  @override
  String get activityFallBackward => 'Simulated fall (backward)';

  @override
  String get activityFallSideways => 'Simulated fall (sideways)';

  @override
  String get placementTrouserPocket => 'Trouser pocket';

  @override
  String get placementHand => 'In the hand';

  @override
  String get placementWaistBag => 'Waist bag';

  @override
  String get placementShirtPocket => 'Shirt pocket';

  @override
  String get backgroundMonitoringTitle => 'Safety monitoring is on';

  @override
  String get backgroundMonitoringBoth =>
      'Fall detection and the Safe Zone keep working while you use other apps.';

  @override
  String get backgroundMonitoringFall =>
      'Fall detection keeps working while you use other apps.';

  @override
  String get backgroundMonitoringSafeZone =>
      'The Safe Zone keeps being checked while you use other apps.';

  @override
  String get safeZoneNoCaregiverAlerts =>
      'No caregiver gets Safe-Zone alerts yet. Link a caregiver account from your Contacts.';

  @override
  String safeZoneCaregiverAlerts(String names) {
    return 'If you leave, $names will get an alert in their app.';
  }

  @override
  String get profileDetailsTitle => 'My profile';

  @override
  String get preferredNameLabel => 'What should the chatbot call you?';

  @override
  String get preferredNameHint =>
      'For example \"Uncle Kow\". Leave empty to use your name.';

  @override
  String get profileSaved => 'Your profile has been updated successfully.';

  @override
  String get profileInvalid =>
      'Please check the profile information and correct the invalid or missing details.';

  @override
  String get profileSaveFailed =>
      'Unable to save the profile changes. Please try again.';

  @override
  String get displaySettingsTitle => 'Display';

  @override
  String get textSizeLabel => 'Text size';

  @override
  String get textSizeStandard => 'Standard';

  @override
  String get textSizeLarge => 'Large';

  @override
  String get textSizeExtraLarge => 'Extra large';

  @override
  String get highContrastSwitch => 'High contrast';

  @override
  String get highContrastHint => 'Stronger colours and darker text';

  @override
  String get chatbotSettingsTitle => 'AI Assistant';

  @override
  String get chatbotAloudSwitch => 'Read chat replies aloud';

  @override
  String get scamSettingsTitle => 'Scam warnings';

  @override
  String get scamAloudSwitch => 'Speak scam warnings aloud';

  @override
  String get scamCaregiverSwitch =>
      'Suggest calling a trusted contact when a scam is likely';

  @override
  String get commonCommandsTitle => 'My favourite commands';

  @override
  String get commonCommandsHint =>
      'These appear as quick buttons in the AI Assistant.';

  @override
  String get commonCommandNotAdded =>
      'This command is already in the list, or the list is full (6).';

  @override
  String get addCommonCommandButton => 'Add command';

  @override
  String get permissionsTitle => 'Phone permissions';

  @override
  String get permissionNotifications => 'Notifications';

  @override
  String get permissionLocation => 'Location';

  @override
  String get permissionMicrophone => 'Microphone';

  @override
  String get permissionAllowed => 'Allowed';

  @override
  String get permissionNotAllowed => 'Not allowed';

  @override
  String get allowButton => 'Allow';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get forgotPasswordButton => 'Forgot password?';

  @override
  String get forgotPasswordTitle => 'Forgot password';

  @override
  String get forgotPasswordIntro =>
      'Enter the e-mail address of your account. We will send you a link to choose a new password.';

  @override
  String get sendResetLinkButton => 'Send reset link';

  @override
  String get resetLinkSentTitle => 'Check your e-mail';

  @override
  String resetLinkSentBody(String email) {
    return 'If an account uses $email, a link to choose a new password has been sent to it. Open the link, set your new password, then sign in here. Check your spam folder if you cannot find it.';
  }

  @override
  String get backToSignInButton => 'Back to sign in';

  @override
  String get resendLinkButton => 'Send the link again';

  @override
  String get errorPasswordResetUnavailable =>
      'This needs cloud sign-in, which is not set up in this version of the app.';

  @override
  String get changePasswordTitle => 'Change password';

  @override
  String get currentPasswordLabel => 'Current password';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get confirmPasswordLabel => 'Type the new password again';

  @override
  String get passwordsDoNotMatch => 'The two new passwords are not the same.';

  @override
  String get passwordChanged => 'Your password has been changed.';

  @override
  String get openingChatbot => 'Opening the well-being chat.';

  @override
  String get openingScamCheck => 'Opening the scam check.';

  @override
  String get openingProfile => 'Opening your profile and settings.';

  @override
  String get recognisedIntentLabel => 'Recognised intent (AI subsystem)';

  @override
  String get tapToSpeak => 'Tap to speak';

  @override
  String get listeningTapToStop => 'Listening… tap to stop';

  @override
  String get listeningHint => 'Speak now…';

  @override
  String get orTypeCommand => 'Or type what you want to do:';

  @override
  String get speechRecognised => 'Speech recognised successfully.';

  @override
  String get micPermissionRequired =>
      'Microphone permission is required to use voice input.';

  @override
  String get micPermissionDenied =>
      'Microphone permission was denied. Please enable microphone access to continue.';

  @override
  String get speechUnclear =>
      'Speech could not be recognised clearly. Please try again.';

  @override
  String get micCaptureFailed =>
      'Unable to capture voice input. Please check your microphone and try again.';

  @override
  String get speechUnavailable =>
      'Speech recognition is currently unavailable. Please try again later.';

  @override
  String get noSpeechDetected => 'No speech was detected. Please try again.';

  @override
  String get chatbotTitle => 'AI Assistant';

  @override
  String get chatbotFab => 'Chat with me';

  @override
  String get chatbotDisclaimer =>
      'Talk about how you feel, or ask me to do something, such as calling your family or setting a reminder. I always ask before doing it. I am not a doctor. In an emergency, press SOS or call 999.';

  @override
  String get chatbotGreeting =>
      'Hello! I\'m here to chat or help. How are you feeling today?';

  @override
  String chatbotGreetingNamed(String name) {
    return 'Hello $name! I\'m here to chat or help. How are you feeling today?';
  }

  @override
  String get chatbotHint => 'Type a message…';

  @override
  String get chatbotQuickLonely => 'I feel lonely';

  @override
  String get chatbotQuickWorried => 'I am worried';

  @override
  String get chatbotQuickHappy => 'I feel happy today';

  @override
  String get chatbotQuickDay => 'I forgot what day it is';

  @override
  String get chatbotNoContact =>
      'Add a trusted contact to call them from here.';

  @override
  String get chatbotSupportLinesTitle => 'Support lines';

  @override
  String get chatbotSupportBefrienders =>
      'Befrienders KL (24 hours): 03-7627 2929';

  @override
  String get chatbotSupportTalianKasih => 'Talian Kasih: 15999';

  @override
  String get chatbotSupportEmergency => 'Emergency: 999';

  @override
  String get chatbotGoToSos => 'Go to the SOS button';

  @override
  String get chatbotClearTitle => 'Clear conversation';

  @override
  String get chatbotClearBody => 'Delete all messages in this chat?';

  @override
  String get tileScamCheck => 'Scam check';

  @override
  String get scamCheckTitle => 'Check for scams';

  @override
  String get scamCheckIntro =>
      'Check a chat for scams, or let the app watch your chats for you. The app only gives advice: it never replies, blocks or pays for you.';

  @override
  String get scamAnalysisCompleted =>
      'Scam analysis completed. Please review the detected risk level.';

  @override
  String get scamRiskHigh => 'High risk';

  @override
  String get scamRiskMedium => 'Medium risk';

  @override
  String get scamRiskLow => 'Low risk';

  @override
  String get scamHighWarning =>
      'High scam risk detected. Do not share money, OTPs, passwords, or personal information.';

  @override
  String get scamMediumWarning =>
      'Possible scam. Do not reply, click links or pay until you have checked with someone you trust.';

  @override
  String get scamLowWarning =>
      'Low scam risk detected. Please remain cautious when communicating with unknown contacts.';

  @override
  String get scamReasonsTitle => 'Why:';

  @override
  String get scamReasonSensitive =>
      'It asks for an OTP, PIN, password or personal details.';

  @override
  String get scamReasonMoney => 'It asks you to pay or transfer money.';

  @override
  String get scamReasonUrgent =>
      'It rushes or threatens you (urgent, blocked account, police).';

  @override
  String get scamReasonPrize => 'It promises a prize or reward.';

  @override
  String get scamReasonLoan => 'It offers a loan, an investment or easy money.';

  @override
  String get scamReasonImpersonation =>
      'It claims to be from a bank, agency or courier.';

  @override
  String get scamReasonVerify =>
      'It asks you to click, log in or verify your account.';

  @override
  String get scamReasonLink => 'It contains a link.';

  @override
  String get scamReasonOddLink => 'The link is shortened or looks unusual.';

  @override
  String get scamReasonUnknownNumber =>
      'It contains a phone number that is not one of your contacts.';

  @override
  String get scamReasonUnknownSender =>
      'The sender or caller is not one of your trusted contacts.';

  @override
  String get scamReasonForeign => 'The number is from overseas.';

  @override
  String get scamReasonHidden => 'The number is hidden or unknown.';

  @override
  String scamMatchedWords(String words) {
    return 'Found: $words';
  }

  @override
  String scamTrustedSender(String name) {
    return '$name is one of your trusted contacts.';
  }

  @override
  String scamAskContact(String name) {
    return 'Ask $name for help';
  }

  @override
  String get scamUnavailable =>
      'Scam detection is currently unavailable. Please try again.';

  @override
  String get scamInsufficient =>
      'There is not enough information to analyse this communication. Please provide additional content.';

  @override
  String get scamHistoryTitle => 'Recent checks';

  @override
  String get scamReasonPersonal =>
      'It asks for personal details such as your name, address or birth date.';

  @override
  String get tileMessages => 'Messages';

  @override
  String get messagesTitle => 'Messages';

  @override
  String unreadMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new messages',
      one: '1 new message',
    );
    return '$_temp0';
  }

  @override
  String get messagesNeedCloud =>
      'Messages need an online account. They are not available in on-device mode.';

  @override
  String get messagesNoneElderly =>
      'No one to message yet. When a family member or caregiver sends a link request from their app, approve it here, then you can message them.';

  @override
  String get messagesNoneCaregiver =>
      'Once an elderly user approves your link request, you can message them here.';

  @override
  String get messagesUnavailable =>
      'Messages are currently unavailable. Please check your internet connection.';

  @override
  String conversationEmpty(String name) {
    return 'No messages yet. Say hello to $name!';
  }

  @override
  String get messageHint => 'Type or tap the microphone';

  @override
  String get messageSendFailed =>
      'The message could not be sent. Please try again.';

  @override
  String get messagesLinkEnded =>
      'This link has ended, so you can no longer send messages.';

  @override
  String get messageViaVoice => 'Sent by voice';

  @override
  String get messageSent => 'Sent';

  @override
  String get messageRead => 'Read';

  @override
  String get checkForScamButton => 'Check for scam';

  @override
  String newMessageTitle(String name) {
    return 'Message from $name';
  }

  @override
  String newMessageSpoken(String name, String text) {
    return 'Message from $name: $text';
  }

  @override
  String get scamReasonBlocked => 'You blocked this sender before.';

  @override
  String scamRiskScore(int score) {
    return 'Risk score: $score / 100';
  }

  @override
  String get scamActionsTitle => 'What would you like to do?';

  @override
  String get scamExplainButton => 'Explain this to me';

  @override
  String get scamNotifyCaregiverButton => 'Tell my family or caregiver';

  @override
  String get scamCaregiverNotified => 'Your family or caregiver has been told';

  @override
  String get scamBlockButton => 'Block this sender';

  @override
  String get scamSenderBlocked => 'Sender blocked: future checks will warn you';

  @override
  String get scamReportButton =>
      'Report to the National Scam Response Centre (997)';

  @override
  String get scamReportInfo =>
      'If you have lost money or shared bank details, call 997 and your bank straight away. You can also check a number or account at semakmule.rmp.gov.my.';

  @override
  String get scamBlockedTitle => 'Blocked senders';

  @override
  String get scamUnblockButton => 'Unblock';

  @override
  String get scamUnknownSender => 'an unknown sender';

  @override
  String scamCaregiverMessage(String level, String sender, String excerpt) {
    return 'Scam check: $level message from $sender. \"$excerpt\" Could you help me check it?';
  }

  @override
  String get scamTipSensitive =>
      'Banks, the police and government offices never ask for your OTP, PIN, password or IC details by message or phone.';

  @override
  String get scamTipMoney =>
      'Do not pay or transfer money to someone you have not met or cannot confirm.';

  @override
  String get scamTipUrgent =>
      'Scammers rush or frighten you so you do not stop to think. Take your time.';

  @override
  String get scamTipPrize =>
      'You cannot win a prize you never entered, and real prizes never ask for a fee.';

  @override
  String get scamTipLoan =>
      'Easy loans, high returns and well-paid home jobs that ask for money first are common scams.';

  @override
  String get scamTipImpersonation =>
      'Call the bank, courier or agency on the number on their official website or your card, not the number in the message.';

  @override
  String get scamTipLink =>
      'Do not tap links in unexpected messages. Open the official app or website yourself.';

  @override
  String get scamTipUnknown =>
      'This sender is not in your trusted contacts. Check with family before you reply.';

  @override
  String get scamTipBlocked =>
      'You blocked this sender earlier because of a scam warning.';

  @override
  String get scamTipNone =>
      'No common scam signs were found, but stay careful with people you do not know.';

  @override
  String get messageScamHigh =>
      'Warning: this message looks like a scam. Do not share money or codes.';

  @override
  String get messageScamMedium =>
      'This message may be a scam. Check before you act.';

  @override
  String get homeActionsTitle => 'What would you like to do?';

  @override
  String get chatbotCardSubtitle => 'Talk about how you feel, any time';

  @override
  String get loginSubtitle => 'Stay connected and safe, every day.';

  @override
  String get openAlertsLabel => 'Open alerts';

  @override
  String get contactFormIntro =>
      'Add someone you trust. You can call them with one tap, and the primary contact is called first in an emergency.';

  @override
  String get contactDetailsSection => 'Details';

  @override
  String get contactEmergencySection => 'In an emergency';

  @override
  String get reminderWhatSection => 'What to remember';

  @override
  String get reminderWhenSection => 'When';

  @override
  String get reminderAlertSection => 'Alert';

  @override
  String get safeZoneFormIntro =>
      'Stand at the centre of the area, for example inside your home, then tap \"Use my current location\".';

  @override
  String get emergencyStatusTitle => 'What has happened';

  @override
  String get changePasswordIntro =>
      'Enter your current password, then choose a new one with at least 6 characters.';

  @override
  String get chatbotMessageRequired => 'Please enter a message before sending.';

  @override
  String fallWillNotify(String relationship) {
    return '$relationship · Primary contact will be notified';
  }

  @override
  String get navChats => 'Chats';

  @override
  String get navProfile => 'Profile';

  @override
  String get greetingMorning => 'Good morning,';

  @override
  String get greetingAfternoon => 'Good afternoon,';

  @override
  String get greetingEvening => 'Good evening,';

  @override
  String get homeSafeZoneNotSet => 'Set up your Safe Zone';

  @override
  String get wellbeingChatLabel => 'AI Assistant';

  @override
  String get appTagline => 'Communication and safety support';

  @override
  String get distanceLabel => 'Distance';

  @override
  String get lastCheckedLabel => 'Last checked';

  @override
  String get detailPlaceLabel => 'Place';

  @override
  String get detailSizeLabel => 'Area size';

  @override
  String get chatbotSubtitle => 'Talk, or ask me to call, remind or check';

  @override
  String get youSaidLabel => 'You said';

  @override
  String get profileSettingsTitle => 'Profile & settings';

  @override
  String get alertDetailTitle => 'Safety alert';

  @override
  String get alertNeedsAttention => 'Needs your attention now';

  @override
  String get alertDetectedAtLabel => 'Detected at';

  @override
  String get alertLocationLabel => 'Location';

  @override
  String get alertLocationShared => 'Shared with the alert';

  @override
  String get noOpenAlerts => 'No open alerts';

  @override
  String get alertSending => 'Sending the alert to your caregivers…';

  @override
  String safeZoneCaregiversAlerted(String names) {
    return '$names has been sent an alert in their app.';
  }

  @override
  String get islandOpen => 'Open';

  @override
  String get profilePhotoTitle => 'Profile photo';

  @override
  String get profilePhotoGallery => 'Choose from photos';

  @override
  String get profilePhotoCamera => 'Take a photo';

  @override
  String get profilePhotoRemove => 'Remove photo';

  @override
  String get profilePhotoChange => 'Change profile photo';

  @override
  String get profilePhotoFailed =>
      'The photo could not be saved. Please try again.';

  @override
  String get voiceUnavailableTitle => 'Voice is not available';

  @override
  String get voiceUnavailableBody => 'Everything is still shown on screen.';

  @override
  String get attachTooltip => 'Attach a photo or file';

  @override
  String get cameraTooltip => 'Take a photo';

  @override
  String get attachSheetTitle => 'Send a photo or file';

  @override
  String get attachPhoto => 'Gallery';

  @override
  String get attachCamera => 'Camera';

  @override
  String get attachFile => 'Document';

  @override
  String get attachmentTooLarge =>
      'This is too large to send. Photos and files can be up to 500 KB.';

  @override
  String get fileOpenFailed => 'This file cannot be opened on this phone.';

  @override
  String get photoPreview => '📷 Photo';

  @override
  String filePreview(String name) {
    return '📎 $name';
  }

  @override
  String get photoSpoken => 'A photo';

  @override
  String fileSpoken(String name) {
    return 'A file: $name';
  }

  @override
  String get openPhotoHint => 'Tap to see the photo';

  @override
  String get closePhoto => 'Close photo';

  @override
  String get chatHint => 'Message';

  @override
  String get pickFromPhoneContacts => 'Choose from phone contacts';

  @override
  String get pickFromPhoneContactsHint =>
      'Pick one person from your phone. Only that person\'s name and number are used.';

  @override
  String get pickedFromPhoneContacts =>
      'Name and number filled in. Please choose the relationship.';

  @override
  String get pickFromPhoneContactsFailed =>
      'Could not open your phone contacts. Please type the details.';

  @override
  String get tapToSpeakSubtitle => 'Ask me to do a task';

  @override
  String get wellbeingChatSubtitle => 'Talk, or ask me to do something';

  @override
  String get chatbotSpeakTooltip => 'Say your message';

  @override
  String alertMapTitle(String name) {
    return 'Where $name was';
  }

  @override
  String alertMapOutsideBy(String distance) {
    return 'About $distance outside the Safe Zone';
  }

  @override
  String get alertMapLegendZone => 'Safe Zone';

  @override
  String get alertMapLegendCentre => 'Centre (home)';

  @override
  String get callFailed => 'Could not open the phone dialler.';

  @override
  String get voiceMessageButton => 'Record a voice message';

  @override
  String get dictateButton => 'Speak to type';

  @override
  String get recordingVoiceHint => 'Recording. Tap send when you finish.';

  @override
  String get holdToTalk => 'Hold to talk';

  @override
  String get holdToTalkHint =>
      'Hold down and speak. Let go to send. Slide left to cancel, or right to turn it into text.';

  @override
  String get releaseToSend => 'Release to send';

  @override
  String get releaseToCancel => 'Release to cancel';

  @override
  String get releaseToConvert => 'Release to convert to text';

  @override
  String get convertToText => 'Convert to text';

  @override
  String get convertingVoice => 'Turning your voice into text…';

  @override
  String get convertFailed => 'Couldn\'t turn it into text.';

  @override
  String get convertNothingHeard => 'No words were heard. Please try again.';

  @override
  String get sendAsVoice => 'Send as voice';

  @override
  String get holdLonger => 'Hold the button down while you speak.';

  @override
  String get switchToVoice => 'Switch to hold to talk';

  @override
  String get switchToKeyboard => 'Switch to keyboard';

  @override
  String get deleteRecordingButton => 'Delete recording';

  @override
  String get sendVoiceMessageButton => 'Send voice message';

  @override
  String get micPermissionNeeded =>
      'Allow microphone access to record voice messages.';

  @override
  String get recordingFailed => 'Could not record. Please try again.';

  @override
  String voicePreview(String duration) {
    return '🎤 Voice message ($duration)';
  }

  @override
  String voiceSpoken(String seconds) {
    return 'A voice message of $seconds seconds';
  }

  @override
  String get playVoiceMessage => 'Play voice message';

  @override
  String get pauseVoiceMessage => 'Pause voice message';

  @override
  String get voicePlayFailed => 'Could not play this voice message.';

  @override
  String get messagePending => 'Waiting to send';

  @override
  String shareWellbeingSwitch(String name) {
    return 'Share my well-being summary with $name';
  }

  @override
  String get shareWellbeingDetail =>
      'Your mood from the Well-being Chat (never what you type), reminders done or missed, and when you last used the app.';

  @override
  String get wellbeingButton => 'Well-being summary';

  @override
  String wellbeingTitle(String name) {
    return '$name\'s well-being';
  }

  @override
  String wellbeingNotShared(String name) {
    return '$name has not shared a well-being summary with you.';
  }

  @override
  String wellbeingWaiting(String name) {
    return 'Waiting for $name\'s phone to share the first summary.';
  }

  @override
  String get wellbeingActivityTitle => 'Activity';

  @override
  String lastActiveAgo(String time) {
    return 'Last used the app $time ago';
  }

  @override
  String get lastActiveJustNow => 'Using the app now';

  @override
  String get lastActiveUnknown => 'No app use recorded yet';

  @override
  String inactiveWarning(String time, String name) {
    return 'No app use for $time. Consider calling $name.';
  }

  @override
  String durationMinutes(int count) {
    return '$count min';
  }

  @override
  String durationHours(int count) {
    return '$count h';
  }

  @override
  String durationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get wellbeingMoodTitle => 'Mood this week';

  @override
  String get moodNone => 'No well-being chats this week.';

  @override
  String moodPrivacyNote(String name) {
    return 'Only the mood is shared, never what $name typed.';
  }

  @override
  String distressWarning(String when) {
    return 'Distress detected $when';
  }

  @override
  String get moodLonely => 'Lonely';

  @override
  String get moodSad => 'Sad';

  @override
  String get moodWorried => 'Worried';

  @override
  String get moodScared => 'Scared';

  @override
  String get moodConfused => 'Confused';

  @override
  String get moodTired => 'Tired';

  @override
  String get moodHappy => 'Happy';

  @override
  String get moodDistressed => 'Distressed';

  @override
  String get moodPhysicalEmergency => 'Felt unwell';

  @override
  String get wellbeingRemindersTitle => 'Medicine & reminders this week';

  @override
  String get remindersDone => 'Done';

  @override
  String get remindersMissed => 'Missed';

  @override
  String get remindersSnoozed => 'Snoozed';

  @override
  String get remindersNone => 'No reminders were due this week.';

  @override
  String missedAt(String title, String when) {
    return 'Missed: $title, $when';
  }

  @override
  String get wellbeingSafetyTitle => 'Safety this week';

  @override
  String get safetySos => 'SOS';

  @override
  String get safetyFalls => 'Possible falls';

  @override
  String get safetyZoneExits => 'Left Safe Zone';

  @override
  String wellbeingUpdated(String when) {
    return 'Updated $when';
  }

  @override
  String linkRequestCallHint(String name, String phone) {
    return '$name will be able to call you on $phone.';
  }

  @override
  String confirmCall(String name) {
    return 'Call $name?';
  }

  @override
  String get confirmCallSomeone => 'Call one of your contacts?';

  @override
  String get confirmCreateReminder => 'Create a reminder?';

  @override
  String confirmCreateReminderTitled(String title) {
    return 'Create a reminder: $title?';
  }

  @override
  String get confirmReadReminder => 'Read your next reminder?';

  @override
  String get confirmOpenReminders => 'Open your reminders?';

  @override
  String get confirmOpenContacts => 'Open your contacts?';

  @override
  String get confirmReadContactName => 'Read the contact\'s name aloud?';

  @override
  String get confirmEmergency =>
      'Start an emergency SOS? Your emergency contacts will be alerted.';

  @override
  String get confirmCheckSafeZone => 'Check whether you are in your Safe Zone?';

  @override
  String get confirmOpenSafeZone => 'Open your Safe Zone?';

  @override
  String get confirmSpeechRate => 'Change how fast I speak?';

  @override
  String get confirmReadMessage => 'Read the message aloud?';

  @override
  String get confirmReadNotification => 'Read your notification aloud?';

  @override
  String get confirmStopSpeaking => 'Stop speaking?';

  @override
  String get confirmReplay => 'Say it again?';

  @override
  String get confirmScamCheck => 'Open the scam check?';

  @override
  String get confirmProfile => 'Open your profile settings?';

  @override
  String get confirmDoIt => 'Do this now?';

  @override
  String get confirmYesButton => 'Yes';

  @override
  String get commandCancelledInChat => 'Okay, I did not do it.';

  @override
  String get wakeWordSwitch => 'Listen for \"Hi Po\"';

  @override
  String get wakeWordDetail =>
      'While this app is open, say \"Hi Po\" and then what you need. The phone listens only for these words; nothing is recorded.';

  @override
  String get wakeWordNotSetUp => '\"Hi Po\" is not set up on this phone yet.';

  @override
  String get wakeWordNeedsMicrophone =>
      'Allow the microphone to use \"Hi Po\".';

  @override
  String get chatToday => 'Today';

  @override
  String get chatYesterday => 'Yesterday';

  @override
  String get videoCallButton => 'Video call';

  @override
  String get callToVideo => 'Video';

  @override
  String get callToVoice => 'Voice only';

  @override
  String callOtherTurnedOnVideo(String name) {
    return '$name turned on video';
  }

  @override
  String callOtherSwitchedToVoice(String name) {
    return '$name switched to voice';
  }

  @override
  String get voiceCallButton => 'Voice call';

  @override
  String get callCalling => 'Calling…';

  @override
  String get callRinging => 'Ringing…';

  @override
  String get callIncomingVoice => 'Incoming voice call';

  @override
  String get callIncomingVideo => 'Incoming video call';

  @override
  String get callConnecting => 'Connecting…';

  @override
  String get callEnded => 'Call ended';

  @override
  String get callDeclined => 'Call declined';

  @override
  String get callNoAnswer => 'No answer';

  @override
  String get callMissed => 'Missed call';

  @override
  String get callConnectFailed =>
      'The call could not connect. Check the internet and try again.';

  @override
  String get callBusy => 'You are already on a call.';

  @override
  String get callPermissionNeeded =>
      'Allow the microphone (and the camera for video calls) to make calls.';

  @override
  String get callAccept => 'Answer';

  @override
  String get callDecline => 'Decline';

  @override
  String get callEnd => 'End';

  @override
  String get callMute => 'Mute';

  @override
  String get callUnmute => 'Unmute';

  @override
  String get callSpeaker => 'Speaker';

  @override
  String get callCameraOff => 'Camera off';

  @override
  String get callCameraOn => 'Camera on';

  @override
  String get callSwitchCamera => 'Flip camera';

  @override
  String get callLogVoiceOut => 'Outgoing voice call';

  @override
  String get callLogVideoOut => 'Outgoing video call';

  @override
  String get callLogVoiceIn => 'Incoming voice call';

  @override
  String get callLogVideoIn => 'Incoming video call';

  @override
  String get callLogVoiceMissed => 'Missed voice call';

  @override
  String get callLogVideoMissed => 'Missed video call';

  @override
  String get callLogNoAnswer => 'No answer';

  @override
  String get callBackHint => 'Call back';

  @override
  String get permissionCamera => 'Camera';

  @override
  String get confirmWakeWordOn => 'Turn on \"Hi Po\"?';

  @override
  String get confirmWakeWordOff => 'Turn off \"Hi Po\"?';

  @override
  String get wakeWordTurnedOn =>
      '\"Hi Po\" is on. While this app is open, say \"Hi Po\" and then what you need.';

  @override
  String get wakeWordTurnedOff =>
      '\"Hi Po\" is off. You can turn it on again here or in Profile.';

  @override
  String get chatbotQuickWakeWordOn => 'Turn on \"Hi Po\"';

  @override
  String get chatbotQuickWakeWordOff => 'Turn off \"Hi Po\"';

  @override
  String alertMapNowTitle(String name) {
    return 'Where $name is now';
  }

  @override
  String liveLocationUpdated(String time) {
    return 'Live location, updated $time ago';
  }

  @override
  String get liveLocationBackInside => 'Back inside the Safe Zone';

  @override
  String get alertMapLegendNow => 'Now';

  @override
  String get alertMapLegendLeftHere => 'Left the zone here';

  @override
  String get phoneCountryTitle => 'Choose the country';

  @override
  String phoneCountryButton(String name, String code) {
    return 'Country: $name, plus $code. Tap to change.';
  }

  @override
  String get verifyEmailTitle => 'Verify your email';

  @override
  String verifyEmailBody(String email) {
    return 'We sent a link to $email. Open your email (for example Gmail), tap the link, then come back here.';
  }

  @override
  String get verifyEmailSpamHint =>
      'No email? Check the Spam or Promotions folder.';

  @override
  String get verifyEmailDone => 'I\'ve verified';

  @override
  String get verifyEmailResend => 'Resend email';

  @override
  String verifyEmailResendIn(int seconds) {
    return 'Resend email ($seconds s)';
  }

  @override
  String get verifyEmailOtherAccount => 'Use a different account';

  @override
  String get verifyEmailNotYet =>
      'Not verified yet. Please tap the link in the email first.';

  @override
  String get verifyEmailSent => 'Email sent again.';

  @override
  String get verifyEmailSendFailed =>
      'Could not send the email. Please try again later.';

  @override
  String get scamChatSectionTitle => 'Check a chat';

  @override
  String get scamChatSectionHint =>
      'Choose who you are chatting with. The app reads their recent messages together and tells you the chance it is a scam.';

  @override
  String get scamNoChats =>
      'You have no chats yet. Link a family member or caregiver first.';

  @override
  String get scamNoMessagesYet => 'No messages received yet';

  @override
  String get scamWatchTitle => 'Automatic scam watch';

  @override
  String get scamWatchHint =>
      'Checks every new chat message for you and warns you straight away.';

  @override
  String scamWatchOnUntil(String time) {
    return 'On until $time';
  }

  @override
  String get scamWatchOnAlways => 'On, always';

  @override
  String get scamWatchOff => 'Off. Choose how long to watch:';

  @override
  String get scamWatchHour => '1 hour';

  @override
  String get scamWatchDay => '1 day';

  @override
  String get scamWatchWeek => '7 days';

  @override
  String get scamWatchAlways => 'Always';

  @override
  String get scamWatchStop => 'Turn off';

  @override
  String get scamShieldOn => 'You are protected';

  @override
  String get scamShieldPartly => 'Partly protected';

  @override
  String get scamShieldOff => 'Protection is off';

  @override
  String get scamShieldWatch => 'Message watch';

  @override
  String get scamShieldCalls => 'Call warnings';

  @override
  String get scamStatusOn => 'On';

  @override
  String get scamStatusOff => 'Off';

  @override
  String get scamCheckChatButton => 'Check';

  @override
  String get scamCheckThisChat => 'Check this chat for scams';

  @override
  String get scamVoiceConverting =>
      'Turning the voice message into text to check it…';

  @override
  String get scamVoiceFailed =>
      'Couldn\'t turn the voice message into text. Please try again.';

  @override
  String get scamSearchChats => 'Search a name';

  @override
  String scamShowAllChats(int count) {
    return 'Show all $count chats';
  }

  @override
  String get scamShowFewerChats => 'Show fewer';

  @override
  String get scamNoChatMatch => 'No one with that name.';

  @override
  String scamShowAllMessages(int count) {
    return 'Show all $count messages';
  }

  @override
  String get scamCloseResult => 'Close the result';

  @override
  String scamLastChecked(Object level) {
    return 'Last check: $level';
  }

  @override
  String scamWatchAlertTitle(String name) {
    return 'Possible scam from $name';
  }

  @override
  String get scamWatchAlertsTitle => 'Warnings from the scam watch';

  @override
  String scamChance(int percent) {
    return 'Scam chance: $percent%';
  }

  @override
  String scamLooksLike(String type) {
    return 'Looks like: $type';
  }

  @override
  String get scamTypeOfficer =>
      'a fake police, court or LHDN officer (\"Macau scam\")';

  @override
  String get scamTypeBank => 'a fake bank or e-wallet warning';

  @override
  String get scamTypeParcel => 'a parcel or delivery scam';

  @override
  String get scamTypeInvestment => 'an investment scam';

  @override
  String get scamTypeJob => 'a job scam';

  @override
  String get scamTypeLove => 'a love scam';

  @override
  String get scamTypePrize => 'a prize scam';

  @override
  String get scamTypeFamily => 'a \"family emergency\" scam';

  @override
  String get scamFlaggedTitle => 'Messages that raised the risk:';

  @override
  String get scamReasonTrustThenAsk =>
      'The chat started friendly, then asked for money, a code or a click.';

  @override
  String get scamReasonRepeated =>
      'Money, codes or pressure came up more than once.';

  @override
  String get scamTipTrustThenAsk =>
      'Scammers often chat kindly for days before asking for money. Call the person on a number you already know to check it is really them.';

  @override
  String get scamSemakMuleTitle =>
      'Check these numbers on Semak Mule (police list of numbers used in scams):';

  @override
  String scamSemakMuleButton(String number) {
    return 'Copy $number and open Semak Mule';
  }

  @override
  String get scamSemakMuleCopied =>
      'Number copied. Paste it into the Semak Mule search box.';

  @override
  String get scamWebFailed => 'Could not open the web page.';

  @override
  String get scamAiNotice =>
      'Checked with Google Gemini AI: the messages you check are sent to Google for this.';

  @override
  String get scamCheckedByAi => 'Checked by Gemini AI';

  @override
  String get scamCheckedOnPhone => 'Checked on this phone';

  @override
  String get scamAiReasonsTitle => 'What the AI noticed:';

  @override
  String caregiverAlertMedication(String name, String medicine) {
    return '$name has not taken their medicine: $medicine';
  }

  @override
  String caregiverAlertNoCheckIn(String name, String time) {
    return '$name has not checked in today (by $time)';
  }

  @override
  String get checkInTitle => 'Daily check-in';

  @override
  String checkInHint(String time) {
    return 'Tap once a day, by $time, so your family knows you are well.';
  }

  @override
  String get checkInButton => 'I\'m OK today';

  @override
  String checkInDone(String time) {
    return 'You checked in today at $time. Thank you!';
  }

  @override
  String get checkInPromptTitle => 'Good day! Are you OK?';

  @override
  String get checkInPromptBody =>
      'Open PulseChat and tap \"I\'m OK today\" so your family knows you are well.';

  @override
  String get checkInSettingsTitle => 'Daily check-in';

  @override
  String get checkInSwitch => 'Daily \"I\'m OK\" check-in';

  @override
  String get checkInSwitchHint =>
      'If you do not check in or open the app by the time below, the app asks if you are OK, then tells your caregivers.';

  @override
  String get checkInTimeLabel => 'Check in by';

  @override
  String checkInDoneAt(String time) {
    return 'Checked in today at $time';
  }

  @override
  String checkInNotYet(String time) {
    return 'Not checked in yet today (by $time)';
  }

  @override
  String checkInLate(String time) {
    return 'Has not checked in today (was due by $time)';
  }

  @override
  String get alertMapLegendHelpHere => 'Asked for help here';

  @override
  String get liveLocationSosEnded =>
      'They said they are safe: sharing has stopped';

  @override
  String get escalationTitle => 'No one has answered yet';

  @override
  String get escalationCall999Button => 'Call 999 (police and ambulance)';

  @override
  String escalationCallContactSpoken(String name) {
    return 'No caregiver has answered yet. Please call $name now.';
  }

  @override
  String get escalationCall999Spoken =>
      'Still no answer. If you need urgent help, call 999 now.';

  @override
  String get caregiverAlertRepeatBody =>
      'Still not acknowledged. Please check on them now.';

  @override
  String get medicalCardTitle => 'Medical card';

  @override
  String get medicalSettingsHint =>
      'Blood type, allergies, illnesses and medicines, for paramedics';

  @override
  String get medicalEditButton => 'Edit';

  @override
  String get medicalEmpty =>
      'No medical information yet. Add it so paramedics know about your allergies and medicines in an emergency.';

  @override
  String get medicalBloodType => 'Blood type';

  @override
  String get medicalAllergies => 'Allergies';

  @override
  String get medicalConditions => 'Illnesses and conditions';

  @override
  String get medicalMedicines => 'Medicines';

  @override
  String get medicalNotes => 'Notes for paramedics';

  @override
  String get medicalNotGiven => 'Not given';

  @override
  String get medicalNotKnown => 'Not known';

  @override
  String get medicalEditTitle => 'Edit medical card';

  @override
  String get medicalEditIntro =>
      'Shown to paramedics from the SOS screen, and on the lock screen during an emergency. Kept on this phone.';

  @override
  String get medicalAllergiesHint => 'For example: penicillin, seafood';

  @override
  String get medicalConditionsHint =>
      'For example: diabetes, high blood pressure';

  @override
  String get medicalMedicinesHint =>
      'For example: Amlodipine 5 mg every morning';

  @override
  String get medicalNotesHint => 'For example: uses a pacemaker';

  @override
  String medicalUseReminders(String list) {
    return 'Use my medicine reminders: $list';
  }

  @override
  String get medicalSaved => 'Medical card saved.';

  @override
  String medicalBloodTypeLine(String type) {
    return 'Blood type: $type';
  }

  @override
  String medicalAllergiesLine(String text) {
    return 'Allergies: $text';
  }

  @override
  String medicalConditionsLine(String text) {
    return 'Conditions: $text';
  }

  @override
  String medicalMedicinesLine(String text) {
    return 'Medicines: $text';
  }

  @override
  String medicalContactLine(String name, String phone) {
    return 'Emergency contact: $name $phone';
  }

  @override
  String get medicalLockScreenTitle => 'SOS: medical information';

  @override
  String get medicalShowButton => 'Show my medical card';

  @override
  String get scamCallTitle => 'Scam call warnings';

  @override
  String get scamCallHint =>
      'While your phone rings, PulseChat warns you about hidden, overseas and unknown numbers, and numbers you blocked. Calls are never blocked.';

  @override
  String get scamCallSwitch => 'Warn me about possible scam calls';

  @override
  String get scamCallRefused =>
      'PulseChat was not allowed to check calls. Turn the switch on again and choose PulseChat when Android asks.';

  @override
  String get scamCallRecentTitle => 'Calls you were warned about';

  @override
  String get scamCallKindBlocked => 'A number you blocked';

  @override
  String get scamCallKindHidden => 'Hidden number';

  @override
  String get scamCallKindOverseas => 'Overseas number';

  @override
  String get scamCallKindUnknown => 'Not in your contacts';

  @override
  String get scamCallClear => 'Clear list';

  @override
  String get scamCallBlocked => 'Warning: a number you blocked is calling';

  @override
  String get scamCallHidden => 'Possible scam call: hidden number';

  @override
  String get scamCallOverseas => 'Possible scam call from overseas';

  @override
  String get scamCallUnknown => 'Unknown caller: be careful';

  @override
  String get scamCallBody =>
      'Never share your OTP, PIN, password or bank details. If they say they are the police or your bank, hang up and call the official number yourself.';

  @override
  String get sosSmsButton => 'Send SOS by SMS';

  @override
  String sosSmsText(String name) {
    return 'SOS from $name (PulseChat): I need help.';
  }

  @override
  String get sosSmsSomeone => 'your family member';

  @override
  String sosSmsLocation(String link) {
    return 'My location: $link';
  }

  @override
  String get sosSmsFailed => 'Could not open the SMS app.';

  @override
  String caregiverAlertLowMedicine(String name, String medicine) {
    return '$name is running low on medicine: $medicine';
  }

  @override
  String get medicineTrackButton => 'Track tablets left (for refills)';

  @override
  String medicineLeft(int count) {
    return '$count left';
  }

  @override
  String medicineDaysLeft(int days) {
    return 'about $days days';
  }

  @override
  String get medicineRefillSoon => 'refill soon';

  @override
  String medicineStockTitle(String medicine) {
    return 'Tablets left: $medicine';
  }

  @override
  String get medicineLeftLabel => 'Tablets left now';

  @override
  String get medicinePerDoseLabel => 'Tablets each time';

  @override
  String get medicineStopTracking => 'Stop counting';

  @override
  String medicineLowTitle(String medicine) {
    return 'Running low: $medicine';
  }

  @override
  String medicineLowBodyDays(int days) {
    return 'About $days days left. Ask your doctor or pharmacy for a refill.';
  }

  @override
  String medicineLowBodyDoses(int count) {
    return '$count left. Ask your doctor or pharmacy for a refill.';
  }

  @override
  String checkRequestTitle(String name) {
    return '$name asks: Are you OK?';
  }

  @override
  String get checkRequestBody => 'Open PulseChat and answer with one tap.';

  @override
  String checkRequestSpoken(String name) {
    return '$name is asking if you are OK. Tap I am OK, or I need help.';
  }

  @override
  String get checkAnswerOk => 'I\'m OK';

  @override
  String get checkAnswerHelp => 'I need help';

  @override
  String get checkAskButton => 'Ask: Are you OK?';

  @override
  String checkAskSent(String name) {
    return 'Asked $name. Their answer will show here.';
  }

  @override
  String checkWaiting(String time) {
    return 'Asked at $time, waiting for an answer';
  }

  @override
  String checkAnsweredOk(String name, String time) {
    return '$name said they are OK ($time)';
  }

  @override
  String checkAnsweredHelp(String name) {
    return '$name said they need help: an SOS has been sent';
  }

  @override
  String get healthTitle => 'My health readings';

  @override
  String get healthSettingsHint =>
      'Blood pressure, blood sugar, heart rate and weight';

  @override
  String get healthIntro =>
      'Write down your readings here. Your doctor and, if you share your well-being, your family can see how they change.';

  @override
  String get healthBloodPressure => 'Blood pressure';

  @override
  String get healthBloodSugar => 'Blood sugar';

  @override
  String get healthHeartRate => 'Heart rate';

  @override
  String get healthWeight => 'Weight';

  @override
  String get healthAddButton => 'Add';

  @override
  String get healthNone => 'No readings yet';

  @override
  String get healthSystolic => 'Top number (systolic)';

  @override
  String get healthDiastolic => 'Bottom number (diastolic)';

  @override
  String get healthSaved => 'Reading saved.';

  @override
  String get healthFlagLow =>
      'Lower than usual. Rest and measure again; call your doctor if you feel unwell.';

  @override
  String get healthFlagHigh =>
      'Higher than usual. Rest and measure again; tell your doctor.';

  @override
  String get healthFlagUrgent =>
      'Very high or very low. If you feel unwell, call your doctor or 999 now.';

  @override
  String get reportButton => 'Weekly report (PDF)';

  @override
  String reportTitle(String name) {
    return 'Weekly report: $name';
  }

  @override
  String reportPeriod(String from, String to) {
    return '$from to $to';
  }

  @override
  String reportFooter(String date) {
    return 'Made with PulseChat on $date. A summary to discuss with a doctor; not a medical record.';
  }

  @override
  String get reportReminders => 'Reminders and medicines';

  @override
  String reportReminderCounts(int done, int snoozed, int missed) {
    return 'Done: $done · Snoozed: $snoozed · Missed: $missed';
  }

  @override
  String reportMissed(String title, String when) {
    return 'Missed: $title ($when)';
  }

  @override
  String get reportCheckInOff => 'Daily check-in is off.';

  @override
  String reportLastCheckIn(String when) {
    return 'Last check-in: $when';
  }

  @override
  String get reportNoCheckIn => 'No check-in recorded.';

  @override
  String get reportMood => 'Mood (from the well-being chat)';

  @override
  String get reportNoMood => 'No mood recorded this week.';

  @override
  String get reportAlerts => 'Alerts this week';

  @override
  String get reportNoAlerts => 'No alerts this week.';

  @override
  String get zoneScheduleTitle => 'When to watch';

  @override
  String get zoneScheduleAlways => 'All the time';

  @override
  String zoneScheduleBetween(String from, String to, String days) {
    return '$from to $to, $days';
  }

  @override
  String get zoneEveryDay => 'every day';

  @override
  String get zoneFrom => 'From';

  @override
  String get zoneTo => 'To';

  @override
  String get zoneDaysHint => 'On these days (none chosen: every day):';

  @override
  String get zonePausedNow => 'Not watching now: outside the chosen times.';

  @override
  String get privacyNoticeTitle => 'Privacy notice';

  @override
  String get privacyIntro =>
      'PulseChat keeps some of your personal information so it can keep you safe and in touch. Here is what, why, and your rights under the Personal Data Protection Act 2010.';

  @override
  String get privacyWhatTitle => 'What is kept';

  @override
  String get privacyWhatBody =>
      'Your name, age, email and phone number; your trusted contacts; reminders and whether you took them; your Safe Zone and, during an SOS or after leaving it, your location; messages and calls with linked family; well-being chat moods (not what you typed), check-ins, health readings and your medical card; scam checks; and app settings.';

  @override
  String get privacyWhoTitle => 'Who can see it';

  @override
  String get privacyWhoBody =>
      'Only you and the family or caregivers you link and approve. You choose what they get: SOS and Safe Zone alerts, and your well-being summary only if you switch it on. Scam checks, and what you say to the AI Assistant (with your contacts\' names and reminder titles), may be sent to Google Gemini to understand them; you can switch the assistant\'s use off in Settings. Nothing is sold or used for advertising.';

  @override
  String get privacyWhereTitle => 'Where it is kept';

  @override
  String get privacyWhereBody =>
      'On this phone, and in Google Firebase (Malaysia region, asia-southeast1) so your family can receive alerts and your data is kept when you change phone. Your medical card, health readings and check-ins stay on this phone (readings are shared only in your well-being summary).';

  @override
  String get privacyRightsTitle => 'Your rights';

  @override
  String get privacyRightsBody =>
      'You can see and correct your information in the app, turn sharing off at any time, unlink a caregiver, and delete your account and data in Settings → Delete my account and data. Messages you already sent stay with the person you sent them to.';

  @override
  String get privacyAgreeButton => 'I agree';

  @override
  String get privacyDisagreeButton => 'I do not agree: sign out';

  @override
  String get privacyAgreeCheckbox =>
      'I have read and agree to the privacy notice';

  @override
  String get privacyAgreeRequired =>
      'Please agree to the privacy notice to create an account.';

  @override
  String get privacyReadButton => 'Read the privacy notice';

  @override
  String get deleteAccountTitle => 'Delete my account and data';

  @override
  String get deleteAccountIntro =>
      'This deletes your account, your contacts, reminders, Safe Zone, health readings, medical card, scam checks, alerts and settings, from this phone and from the cloud. Your caregiver links end. This cannot be undone.';

  @override
  String get deleteAccountKept =>
      'Messages you already sent stay in the other person\'s chat.';

  @override
  String get deleteAccountButton => 'Delete everything';

  @override
  String get deleteAccountConfirmTitle => 'Delete your account?';

  @override
  String get deleteAccountConfirmBody =>
      'Everything listed will be deleted and cannot be brought back.';

  @override
  String get deleteAccountDone => 'Your account and data have been deleted.';

  @override
  String caregiverAlertLowBattery(String name, String level) {
    return '$name\'s phone battery is low ($level)';
  }

  @override
  String caregiverAlertNoMovement(String name, String hours) {
    return '$name\'s phone has not moved for $hours hours';
  }

  @override
  String lowBatteryTitle(int level) {
    return 'Battery low: $level%';
  }

  @override
  String get lowBatteryBody =>
      'Please charge your phone so SOS and your safety alerts keep working.';

  @override
  String get phoneWatchTitle => 'Phone checks';

  @override
  String get lowBatterySwitch => 'Tell my caregivers when my battery is low';

  @override
  String get lowBatterySwitchHint =>
      'At 15%, so SOS and the safety alerts keep working.';

  @override
  String get noMovementSwitch =>
      'Tell my caregivers if my phone does not move for 6 hours';

  @override
  String get noMovementSwitchHint =>
      'Between 8:00 and 21:00. Only useful if you keep the phone with you.';

  @override
  String get backupCaregiverSwitch => 'Backup caregiver';

  @override
  String get backupCaregiverDetail =>
      'Only alerted if nobody answers an SOS or fall within 3 minutes.';

  @override
  String get backupCaregiverNote =>
      'You are a backup caregiver: you are alerted if nobody else answers within 3 minutes.';

  @override
  String get otherPlacesTitle => 'Other safe places';

  @override
  String get otherPlacesHint =>
      'Like your daughter\'s home or the clinic. You are safe in any of them; caregivers are alerted only after you leave them all.';

  @override
  String get addPlaceHereButton => 'Add the place where I am now';

  @override
  String get placeNameLabel => 'Name of this place';

  @override
  String removePlaceTooltip(Object name) {
    return 'Remove $name';
  }

  @override
  String placeAdded(Object name) {
    return '$name added as a safe place';
  }

  @override
  String get placeAddFailed =>
      'Could not find where you are clearly enough. Try again near a window or outside.';

  @override
  String briefingGreeting(Object name) {
    return 'Good morning, $name.';
  }

  @override
  String get briefingGreetingNoName => 'Good morning.';

  @override
  String briefingDate(Object date) {
    return 'Today is $date.';
  }

  @override
  String briefingItem(String title, String time) {
    return '$title at $time';
  }

  @override
  String briefingMedicines(Object list) {
    return 'Your medicines today: $list.';
  }

  @override
  String get briefingNoMedicine => 'No medicines today.';

  @override
  String briefingAppointments(Object list) {
    return 'Appointments: $list.';
  }

  @override
  String briefingTasks(Object list) {
    return 'Also today: $list.';
  }

  @override
  String get briefingNothing => 'Nothing is planned for today.';

  @override
  String briefingLow(Object names) {
    return 'Running low: $names. Please ask for more soon.';
  }

  @override
  String get briefingEnd => 'Have a good day.';

  @override
  String get briefingCardTitle => 'Today\'s plan';

  @override
  String get briefingCardButton => 'Read it to me';

  @override
  String get briefingSettingsTitle => 'Morning briefing';

  @override
  String get briefingSwitch => 'Read my plan each morning';

  @override
  String get briefingSwitchHint =>
      'The first time you open the app before noon: the date, medicines, appointments and tasks.';

  @override
  String get briefingReadNow => 'Read today\'s plan now';

  @override
  String get leaveLabel => 'Remind me to leave';

  @override
  String get leaveOff => 'No';

  @override
  String leaveNowTitle(Object title) {
    return 'Time to leave for $title';
  }

  @override
  String leaveNowBody(Object time) {
    return 'Your appointment is at $time. Take your IC and medicines.';
  }

  @override
  String tourStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourNext => 'Next';

  @override
  String get tourBack => 'Back';

  @override
  String get tourDone => 'Start using PulseChat';

  @override
  String get tourReadAloud => 'Read aloud';

  @override
  String get tourOpen => 'How to use PulseChat';

  @override
  String get tourWelcomeTitle => 'Welcome to PulseChat';

  @override
  String get tourWelcomeBody =>
      'A quick tour of what this app does for you. It takes about one minute.';

  @override
  String get tourSosTitle => 'Help with one button';

  @override
  String get tourSosBody =>
      'If you need help, press and hold the red SOS button for 2 seconds. Your family is alerted at once and can see where you are.';

  @override
  String get tourRemindersTitle => 'Medicines and appointments';

  @override
  String get tourRemindersBody =>
      'Your reminders ring at the right time and can be read aloud. Tap Taken or Done when you have finished.';

  @override
  String get tourVoiceTitle => 'Just say it';

  @override
  String get tourVoiceBody =>
      'Tap the microphone, or say \"Hi Po\", then say what you need, like \"call my daughter\" or \"remind me to take my medicine at 8\".';

  @override
  String get tourSafetyTitle => 'Staying safe';

  @override
  String get tourSafetyBody =>
      'Safe Zone, fall detection and scam check are on the home screen. You can change all of them, and this tour, in Settings.';

  @override
  String get aiAssistantSwitch => 'Smarter assistant (Gemini)';

  @override
  String get aiAssistantSwitchHint =>
      'Understands everyday speech and several tasks at once. What you say, with your contacts\' names and reminder titles, is sent to Google Gemini. Off: everything stays on this phone.';

  @override
  String get navHealth => 'Health';

  @override
  String get healthTabTitle => 'Health';

  @override
  String get stepsTitle => 'Steps';

  @override
  String get stepsTodayLabel => 'steps today';

  @override
  String stepsGoal(Object goal) {
    return 'Goal: $goal steps';
  }

  @override
  String get stepsGoalReached => 'Goal reached today. Well done!';

  @override
  String get stepsGoalTitle => 'Daily step goal';

  @override
  String get stepsEnable => 'Count my steps';

  @override
  String get stepsEnableHint =>
      'Uses the phone\'s own step counter. Keep the phone with you, for example in a pocket.';

  @override
  String get stepsPermissionNeeded =>
      'Allow \"Physical activity\" for PulseChat to count your steps.';

  @override
  String get sleepTitle => 'Sleep';

  @override
  String sleepLength(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String sleepLastNight(Object length) {
    return 'Last night: $length';
  }

  @override
  String get sleepNone => 'No sleep recorded for last night.';

  @override
  String get sleepLog => 'Log my sleep';

  @override
  String get sleepBedtime => 'When did you go to bed?';

  @override
  String get sleepWake => 'When did you wake up?';

  @override
  String get sleepInvalid =>
      'Please check the times: sleep must end before now and be shorter than a day.';

  @override
  String get foodTitle => 'Food and calories';

  @override
  String foodEaten(Object kcal) {
    return 'Eaten today: $kcal kcal';
  }

  @override
  String foodBurned(Object kcal) {
    return 'Burned today: $kcal kcal';
  }

  @override
  String get foodNone => 'Nothing added today.';

  @override
  String get foodAdd => 'Add food or drink';

  @override
  String get foodQuick =>
      'Quick choices (kcal for one usual serving, a guide):';

  @override
  String get foodName => 'Food or drink';

  @override
  String get foodKcal => 'Calories (kcal)';

  @override
  String foodRemove(Object name) {
    return 'Remove $name';
  }

  @override
  String get foodPhoto => 'Take a photo of your food';

  @override
  String get foodPhotoGallery => 'Choose a photo';

  @override
  String get foodPhotoHint =>
      'Gemini AI guesses the food and calories. You check it before it is saved.';

  @override
  String get foodPhotoWorking => 'Gemini is looking at your food…';

  @override
  String get foodPhotoReviewTitle => 'Is this right?';

  @override
  String get foodPhotoReviewNote =>
      'A guess from Gemini AI, not exact. Change anything that is wrong.';

  @override
  String foodPhotoTotal(Object kcal) {
    return 'Total: $kcal kcal';
  }

  @override
  String get foodPhotoNotFood =>
      'No food or drink was found in the photo. Please try again.';

  @override
  String get foodPhotoFailed =>
      'Couldn\'t check the photo. Please try again, or add the food yourself.';

  @override
  String get foodPhotoTryAgain => 'Try again';

  @override
  String foodCheckMatches(String name, int grams) {
    return 'Checked with the food database: $name, about $grams g';
  }

  @override
  String foodCheckDiffers(String name, int grams) {
    return 'Gemini and the food database differ ($name, about $grams g). Choose one:';
  }

  @override
  String foodCheckTable(int kcal) {
    return 'Food database: $kcal kcal';
  }

  @override
  String foodCheckGemini(int kcal) {
    return 'Gemini: $kcal kcal';
  }

  @override
  String get foodCheckAiOnly =>
      'Not in the food database: Gemini AI estimate only';

  @override
  String get foodTableSource =>
      'Food database: Indonesian Food Composition Table (TKPI), calories per 100 g.';

  @override
  String get foodSearchLabel => 'Search the food list';

  @override
  String get foodGramsLabel => 'Amount (g)';

  @override
  String get foodSearchNone =>
      'Not in the food list. Type the name and calories yourself.';

  @override
  String foodGuideOf(Object kcal) {
    return 'of a $kcal kcal daily guide';
  }

  @override
  String get foodTodayTitle => 'Today\'s food';

  @override
  String get foodAddByName => 'Add by name';

  @override
  String get foodStatsTitle => 'Food database check';

  @override
  String foodStatsAgree(int matched, int compared, int percent) {
    return 'Gemini agreed with the food database $matched of $compared times ($percent%)';
  }

  @override
  String foodStatsMissing(int count) {
    return '$count foods were not in the database (Gemini only)';
  }

  @override
  String foodStatsKept(int count) {
    return 'You chose Gemini\'s value $count times';
  }

  @override
  String get foodStatsHint =>
      'Agreed means the two were within 30% of each other.';

  @override
  String foodReviewSave(Object kcal) {
    return 'Save $kcal kcal';
  }

  @override
  String foodPhotoSaved(Object kcal) {
    return 'Added $kcal kcal.';
  }

  @override
  String get fromHealthConnect => 'from Health Connect';

  @override
  String get readingsSectionTitle => 'Blood pressure and more';

  @override
  String get hcTitle => 'Health Connect';

  @override
  String get hcIntro =>
      'PulseChat reads your health data from Health Connect, where your watch\'s app and other health apps save it. PulseChat only reads it.\n\nFor a Xiaomi watch (for example the Watch S4):\n1. Open Mi Fitness and make sure the watch is synced.\n2. In Mi Fitness, open Profile, then Third-party data, then Health Connect, and allow heart rate, sleep, blood oxygen and steps.\n3. Come back here, tap Connect Health Connect, and allow PulseChat to read them.\n\nSamsung Health, Fitbit, Google Fit and other apps work the same way. No watch? Type your readings in on this page, or tell the assistant, for example \"my blood pressure is 130 over 85\".';

  @override
  String get hcConnect => 'Connect Health Connect';

  @override
  String get hcInstall => 'Install Health Connect';

  @override
  String get hcUnavailable =>
      'Health Connect is not available on this phone. Your steps are still counted by the phone, and you can log sleep and food here.';

  @override
  String get healthGuideNote =>
      'A guide to help you stay active, not medical advice.';

  @override
  String careStepsToday(Object steps) {
    return 'Today: $steps steps';
  }

  @override
  String careSlept(int hours, int minutes) {
    return 'slept $hours h $minutes min';
  }

  @override
  String get stepsNoSensor =>
      'This phone has no step counter. Connect Health Connect below to see steps from a watch or another health app.';

  @override
  String get feedbackTitle => 'Send feedback';

  @override
  String get feedbackSettingsHint => 'Tell us what to improve';

  @override
  String get feedbackIntro =>
      'Tell us what is not working well or what would make PulseChat better for you. The team reads every message.';

  @override
  String get feedbackTopicQuestion => 'What is it about?';

  @override
  String get feedbackTopicAi => 'AI Assistant';

  @override
  String get feedbackTopicReminders => 'Reminders';

  @override
  String get feedbackTopicSafety => 'SOS and safety';

  @override
  String get feedbackTopicMessages => 'Messages and calls';

  @override
  String get feedbackTopicHealth => 'Health';

  @override
  String get feedbackTopicOther => 'Something else';

  @override
  String get feedbackRatingQuestion => 'How happy are you with it?';

  @override
  String get feedbackRating1 => 'Very unhappy';

  @override
  String get feedbackRating2 => 'Unhappy';

  @override
  String get feedbackRating3 => 'Okay';

  @override
  String get feedbackRating4 => 'Happy';

  @override
  String get feedbackRating5 => 'Very happy';

  @override
  String get feedbackMessageQuestion =>
      'What happened, or what should we improve?';

  @override
  String get feedbackMessageHint =>
      'For example: the assistant did not understand me when I asked to call my son.';

  @override
  String get feedbackIncludeChat => 'Include my last AI chat messages';

  @override
  String feedbackIncludeChatHint(int count) {
    return 'The last $count lines, to help us see what went wrong.';
  }

  @override
  String get feedbackSend => 'Send feedback';

  @override
  String get feedbackThanks =>
      'Thank you! Your feedback helps us improve PulseChat.';

  @override
  String get feedbackNeedSomething =>
      'Choose a face or write a few words first.';

  @override
  String get feedbackPrivacy =>
      'Sent with your account, language and whether you are an elderly user or a caregiver, so the team can understand it. It is never shared with your family.';

  @override
  String get confirmFeedback =>
      'Sorry it didn\'t work well. Would you like to give feedback?';

  @override
  String get openingFeedback => 'Opening the feedback form.';

  @override
  String get spokenLast => 'Said just now';

  @override
  String get remindersBannerEmpty => 'No reminders coming up · Tap to add one';

  @override
  String get messageOptionsHint =>
      'show options: react, reply, copy, check for scam and more';

  @override
  String get messageCopy => 'Copy';

  @override
  String get messageCopied =>
      'Copied. To paste, press and hold the message box, then tap Paste.';

  @override
  String get messageSelectText => 'Select part of the text';

  @override
  String get messageScamCheckDetail =>
      'Not sure about this message? Check it now.';

  @override
  String get messageReply => 'Reply';

  @override
  String get messageForward => 'Forward';

  @override
  String get messageShare => 'Share';

  @override
  String get messageInfo => 'Message info';

  @override
  String get messageDelete => 'Delete';

  @override
  String get messageActionFailed =>
      'That did not work. Check the internet and try again.';

  @override
  String get messageForwardTo => 'Forward to';

  @override
  String messageForwarded(String name) {
    return 'Forwarded to $name';
  }

  @override
  String get messageInfoSent => 'Sent';

  @override
  String get messageInfoReceived => 'Received';

  @override
  String get messageInfoNotRead => 'Not read yet';

  @override
  String get messageDeleteTitle => 'Delete for everyone?';

  @override
  String get messageDeleteBody =>
      'The message will be removed for both of you, and \"This message was deleted\" is shown instead.';

  @override
  String get messageDeleted => 'This message was deleted';

  @override
  String get messageDeletedByYou => 'You deleted this message';

  @override
  String get messageForwardedLabel => 'Forwarded';

  @override
  String messageReactions(String emojis) {
    return 'Reactions: $emojis';
  }

  @override
  String get messageRemoveReaction => 'remove your reaction';

  @override
  String get replyYou => 'You';

  @override
  String replyingTo(String name) {
    return 'Replying to $name';
  }

  @override
  String get cancelReply => 'Cancel reply';

  @override
  String get screenTimeTitle => 'Screen time';

  @override
  String get screenTimeIntro =>
      'See how long you use the phone each day, and how much time you spend away from the screen.';

  @override
  String get screenTimeAllow => 'Turn on screen time';

  @override
  String get screenTimeAllowHint =>
      'Your phone opens \"Usage access\". Tap PulseChat, switch it on, then come back.';

  @override
  String get screenTimeOnToday => 'On the screen today';

  @override
  String get screenTimeOffToday => 'Away from the screen today (7 am – 10 pm)';

  @override
  String get screenTimeLegendOn => 'on screen';

  @override
  String get screenTimeLegendOff => 'away from the screen';

  @override
  String get screenTimeBalanced =>
      'Good balance. Keep taking breaks away from the screen.';

  @override
  String get screenTimeHigh =>
      'That is a lot of screen time today. Rest your eyes for a few minutes every hour, or take a short walk.';

  @override
  String get screenTimeLateNight =>
      'You used the phone late last night. Putting it away by 10 pm helps you sleep better.';

  @override
  String get screenTimeFailed =>
      'Screen time could not be read right now. Try again later.';

  @override
  String get screenTimeRefresh => 'Refresh';

  @override
  String get healthReportTitle => 'Health report';

  @override
  String get healthReportButton => 'My health report';

  @override
  String get healthReportButtonHint =>
      'Steps, sleep, screen time, food and readings in charts, to share with family or a doctor.';

  @override
  String get healthReportIntro =>
      'Everything from your Health tab in one place. Family who you share your well-being with also see these charts.';

  @override
  String get healthReportEmpty =>
      'No health data yet. Count your steps, log your sleep or add a reading on the Health tab.';

  @override
  String get healthReportHighlights => 'This week';

  @override
  String get healthReportCharts => 'Charts';

  @override
  String get healthReportShare => 'Share as PDF';

  @override
  String get healthReportPdfName => 'Health report';

  @override
  String get healthReportLast7 => 'Last 7 days';

  @override
  String get healthReportLast14 => 'Last 14 days';

  @override
  String healthReportAvgSteps(String steps) {
    return 'Average steps: $steps a day';
  }

  @override
  String healthReportAvgSleep(String length) {
    return 'Average sleep: $length a night';
  }

  @override
  String healthReportAvgScreen(String length) {
    return 'Average screen time: $length a day';
  }

  @override
  String healthReportLateNight(int count) {
    return 'Days with phone use late at night: $count';
  }

  @override
  String healthReportOutOfRange(int count) {
    return 'Readings outside the usual range: $count';
  }

  @override
  String healthReportUrgent(int count) {
    return 'Readings that need a doctor soon: $count';
  }

  @override
  String get healthReportAllNormal =>
      'All health readings were in the usual range.';

  @override
  String get healthChartSteps => 'Steps each day';

  @override
  String get healthChartSleep => 'Sleep each night (hours)';

  @override
  String get healthChartScreen => 'Screen time each day (hours)';

  @override
  String get healthChartCalories => 'Food eaten each day (kcal)';

  @override
  String healthChartReading(String type, String unit) {
    return '$type ($unit)';
  }

  @override
  String get healthSeriesSystolic => 'Top number';

  @override
  String get healthSeriesDiastolic => 'Bottom number';

  @override
  String get healthSeriesKcal => 'kcal eaten';

  @override
  String healthChartHighFrom(String value) {
    return 'High from $value';
  }

  @override
  String get summaryFood => 'Eaten';

  @override
  String get emptyChatsTitle => 'No chats yet';

  @override
  String get emptyChatsBody =>
      'Ask your family to link with you in their PulseChat app. Their request will appear here to approve.';

  @override
  String get emptyLinkedTitle => 'No one linked yet';

  @override
  String get emptyLinkedBody =>
      'Tap \"Link an elderly user\" and enter the email they registered with.';

  @override
  String get emptyAlertsBody =>
      'You will see SOS, fall and Safe Zone alerts here.';

  @override
  String get learnMore => 'Learn more';

  @override
  String get openMyProfile => 'Open my profile';

  @override
  String get scamCheckIntroShort =>
      'Check your chats for scams. The app only gives advice.';

  @override
  String get scamChatSectionShort => 'Choose a chat to check it for scams.';

  @override
  String get outingShort => 'Tell your family what you are doing.';

  @override
  String get alarmShort => 'Full screen with the alarm sound, even on silent.';

  @override
  String get wakeWordShort => 'Say \"Hi Po\", then what you need.';

  @override
  String get checkInShort =>
      'A daily \"I\'m OK\", so your family knows you are fine.';

  @override
  String get aiAssistantShort => 'Gemini AI understands everyday speech.';

  @override
  String get shareWellbeingShort =>
      'Your mood and reminders, never what you type.';

  @override
  String get healthIntroShort => 'Write down your readings here.';

  @override
  String get healthReportShort =>
      'Everything from your Health tab in one place.';

  @override
  String get hcIntroShort =>
      'Connect Health Connect to see the heart rate, blood oxygen, sleep and steps your watch or health apps record.';

  @override
  String get linkPrivacyShort => 'What you will receive once they approve.';

  @override
  String get showLess => 'Show less';

  @override
  String get fallDetectionShort =>
      'After a hard fall, the phone asks if you are OK. If you do not answer in 15 seconds, help is requested.';

  @override
  String get monitoringOnShort => 'Checked every 15 seconds';

  @override
  String get otherPlacesShort => 'You are safe in any of these places too.';

  @override
  String get privacyWhatShort =>
      'Your details, contacts, reminders and safety information.';

  @override
  String get privacyWhoShort =>
      'Only you and the family or caregivers you approve.';

  @override
  String get privacyWhereShort =>
      'On this phone, and in Google Firebase in Malaysia.';

  @override
  String get privacyRightsShort =>
      'See, correct or delete your information at any time.';

  @override
  String get loadingLabel => 'Loading';

  @override
  String get callByPhoneInstead => 'Call by phone instead';

  @override
  String get feedbackOfferTitle => 'Sorry it didn\'t work well';

  @override
  String get feedbackOfferBody =>
      'Tell us what went wrong, and we will make PulseChat better.';

  @override
  String get feedbackGive => 'Give feedback';

  @override
  String get feedbackNotNow => 'Not now';

  @override
  String get feedbackDeclined =>
      'No problem. You can send feedback any time from Profile.';

  @override
  String get assistantModeAi => 'Gemini AI · ask me anything';

  @override
  String get assistantModeBasic => 'Basic mode · prepared replies';

  @override
  String get checkInHide => 'Hide until tomorrow';

  @override
  String get contactsSearch => 'Search contacts';

  @override
  String get contactsSearchClose => 'Close search';

  @override
  String get contactsSearchHint => 'Search name or number';

  @override
  String get contactsInviteFriends => 'Invite friends';

  @override
  String get contactsInviteFriendsHint =>
      'Ask family and friends to join PulseChat';

  @override
  String get contactsInviteMessage =>
      'Hi! I use PulseChat to keep in touch with family and stay safe. Please install PulseChat and register with your phone number, so we can chat and make video calls.';

  @override
  String get contactsAddHint => 'Add family and friends who use PulseChat';

  @override
  String get contactsEmptyHint =>
      'Add the people you call most, and someone to call in an emergency.';

  @override
  String get contactsNoResults => 'No contacts found';

  @override
  String get contactsNoResultsHint =>
      'Try another name or number, or choose “All”.';

  @override
  String get contactsTrustedSection => 'Trusted contacts';

  @override
  String get contactsOtherSection => 'Other contacts';

  @override
  String get contactsFilterAll => 'All';

  @override
  String get contactsFilterCaregivers => 'Caregivers';

  @override
  String get contactsFilterElderly => 'Elderly';

  @override
  String get contactsSortAZ => 'A–Z';

  @override
  String contactMessageTooltip(String name) {
    return 'Message $name';
  }

  @override
  String contactPhoneTooltip(String name) {
    return 'Call $name by phone';
  }

  @override
  String contactOnApp(String role) {
    return 'On PulseChat · $role';
  }

  @override
  String get contactActionMessage => 'Message';

  @override
  String get contactActionPhone => 'Phone';

  @override
  String get contactActionInvite => 'Invite';

  @override
  String get contactEmailLabel => 'Email';

  @override
  String contactLinkedNote(String name) {
    return '$name linked their PulseChat account to yours: you can message, voice call and video call them here. “Phone” uses your phone line and works without internet.';
  }

  @override
  String contactNotOnAppNote(String name) {
    return '$name is not on PulseChat yet, so calls use your phone line. Invite them to chat and video call.';
  }

  @override
  String contactElderlyOnAppNote(String name) {
    return '$name also uses PulseChat. Calls use your phone line; chats and video calls in PulseChat are with family and caregivers who link to you.';
  }

  @override
  String contactCaregiverOnAppNote(String name) {
    return '$name has a PulseChat caregiver account. To message and video call here and get your alerts, ask them to send you a link request from their app.';
  }

  @override
  String get sharingOn => 'On';

  @override
  String get sharingOff => 'Off';

  @override
  String get sharingWellbeingTitle => 'Well-being summary';

  @override
  String sharingTitle(String name) {
    return 'What $name can see';
  }

  @override
  String get sharingPageTitle => 'Sharing and alerts';

  @override
  String get sharingLinkEnded => 'This caregiver is no longer linked.';

  @override
  String get sharingSaved => 'Saved';

  @override
  String sharingIntro(String name) {
    return 'Choose which alerts $name gets and what they can see. You can change this any time.';
  }

  @override
  String get sharingTheyGet => 'They get:';

  @override
  String get sharingEmergencyWhen =>
      'When: you press SOS, or a fall is detected and you do not cancel it.';

  @override
  String get sharingEmergencyItemAlert =>
      'An urgent alert on their phone, even when their app is closed';

  @override
  String get sharingEmergencyItemLocation =>
      'Where you are at that moment, on a map';

  @override
  String get sharingEmergencyItemCall =>
      'Your phone number, to call you back straight away';

  @override
  String sharingEmergencyOffNote(String name) {
    return '$name will not be told if you need help. Keep this on for at least one family member.';
  }

  @override
  String get sharingSafeZoneWhen =>
      'When: you leave a Safe Zone you set up, for example home.';

  @override
  String get sharingSafeZoneItemZone => 'Which Safe Zone you left, and when';

  @override
  String get sharingSafeZoneItemLocation => 'Where you are, on a map';

  @override
  String get sharingWellbeingWhen =>
      'When: updated through the day while you use PulseChat. They can also download a weekly report.';

  @override
  String get sharingItemMood =>
      'Your mood from the Well-being Chat (never what you type)';

  @override
  String get sharingItemReminders =>
      'Reminders and medicines done, snoozed or missed';

  @override
  String get sharingItemCheckIn =>
      'Your daily check-in, and when you last used the app';

  @override
  String get sharingItemActivity => 'Steps, sleep and food (calories) each day';

  @override
  String get sharingItemScreen => 'Screen time and time away from the phone';

  @override
  String get sharingItemHealth =>
      'Health readings: blood pressure, blood sugar, heart rate and weight';

  @override
  String get sharingItemReport =>
      'Charts of all of this, and a weekly PDF report';

  @override
  String get sharingNeverTitle => 'Never shared';

  @override
  String get sharingNeverBody =>
      'Your messages with other people, what you type to the AI Assistant, your contacts and your photos.';

  @override
  String sharingStopAll(String name) {
    return 'Stop sharing with $name';
  }

  @override
  String get phoneCheckChecking => 'Checking PulseChat…';

  @override
  String phoneCheckOnApp(String name, String role) {
    return 'On PulseChat: $name ($role)';
  }

  @override
  String get phoneCheckNotOnApp =>
      'This number is not on PulseChat. You can still save it and call by phone, or invite them later.';

  @override
  String get phoneCheckUnknown =>
      'Could not check PulseChat right now. You can still save the number.';

  @override
  String phoneCheckUseName(String name) {
    return 'Use the name “$name”';
  }

  @override
  String get contactUseOtherName => 'Use a different name';

  @override
  String get contactAlreadySavedTitle => 'Already in your contacts';

  @override
  String contactAlreadySavedBody(String name) {
    return 'This number is already saved as $name. Open that contact to change it, or to invite them to connect.';
  }

  @override
  String get contactOpenExisting => 'Open contact';

  @override
  String get errorUnlikelyPhone =>
      'This number does not look real. Please check it.';

  @override
  String get errorOwnNumber =>
      'This is your own number. Enter the number of the person you want to add.';

  @override
  String get phoneCheckNotOnAppBlocked =>
      'This number is not on PulseChat, so it cannot be added. Invite them to join first.';

  @override
  String get contactNotOnAppTitle => 'Not on PulseChat yet';

  @override
  String get contactMustBeOnApp =>
      'Only people who use PulseChat can be added. Ask them to install PulseChat and register with this phone number, then add them again.';

  @override
  String get contactCheckNeeded =>
      'Could not check whether this number uses PulseChat. Connect to the internet and try again.';

  @override
  String get profileSetPhoto => 'Set photo';

  @override
  String get profileEditInfo => 'Edit info';

  @override
  String get profileMobile => 'Mobile';

  @override
  String get profileNoPhone => 'Add your phone number';

  @override
  String get profileCalledBy => 'What the assistant calls you';

  @override
  String get healthAddTitle => 'Add to Health';

  @override
  String get healthHoursShort => 'h';

  @override
  String get formFixHighlighted =>
      'Please fill in or correct the highlighted part first.';

  @override
  String get phoneCountrySearch => 'Search country or code';

  @override
  String get micButton => 'Voice';

  @override
  String get micDictateHint =>
      'Say your message: the words appear for you to check, then send.';

  @override
  String get micVoiceHint => 'Record your voice and send it as it is.';

  @override
  String get chatKeyboardMode => 'Keyboard';

  @override
  String get chatVoiceMode => 'Hold to talk mode';

  @override
  String get chatHoldToTalk => 'Hold to talk';

  @override
  String get chatHoldToTalkHint =>
      'Hold to record a voice message, let go to send. Or tap once to record, then press Send.';

  @override
  String get chatReleaseToSend => 'Release to send';

  @override
  String get chatReleaseToCancel => 'Release to cancel';

  @override
  String get chatSlideUpToCancel => 'Slide up to cancel';

  @override
  String get chatMore => 'More';

  @override
  String get healthTipsTitle => 'Today\'s tips for you';

  @override
  String get healthAboutPrompt =>
      'Add your height in Profile for goals that fit you';

  @override
  String get healthAboutPrivacy =>
      'For tips, Gemini AI gets these with your health records, but never your name.';

  @override
  String healthBasedOn(String details) {
    return 'Based on $details';
  }

  @override
  String healthBasedAge(int age) {
    return '$age years';
  }

  @override
  String get healthDetailsTitle => 'My health details';

  @override
  String get healthDetailsHint =>
      'Add your height for health goals that fit you';

  @override
  String get healthDetailsIntro =>
      'Your age, height and sex help the Health tab suggest tips and goals that fit you.';

  @override
  String get healthDetailsNoAge => 'Not given';

  @override
  String get healthDetailsAuto =>
      'Also used, without asking: your weight from your latest weight reading, how much you move from your steps, and your conditions and allergies from your medical card.';

  @override
  String get healthDetailsSaved => 'Health details saved';

  @override
  String get healthGoalsTitle => 'Suggested goals for you';

  @override
  String get healthGoalSteps => 'Steps a day';

  @override
  String get healthGoalSleep => 'Sleep a night';

  @override
  String get healthGoalFood => 'Food a day';

  @override
  String healthGoalNow(String value) {
    return 'Now $value';
  }

  @override
  String get healthGoalsUse => 'Set as my goals';

  @override
  String get healthGoalsSet => 'Your goals are updated';

  @override
  String get healthGoalsInUse => 'These are your goals now';

  @override
  String get healthGoalsWhyBasic =>
      'Based on your age, height, weight and how much you move, building up slowly from what you do now. Ask your doctor if you are not sure.';

  @override
  String get healthAboutAdd => 'Add';

  @override
  String get healthAboutEdit => 'Edit';

  @override
  String get healthAboutHeight => 'Height (cm)';

  @override
  String get healthAboutSex => 'Sex';

  @override
  String get healthAboutMale => 'Male';

  @override
  String get healthAboutFemale => 'Female';

  @override
  String get healthAboutSave => 'Save';

  @override
  String get healthAboutBadHeight => 'Enter your height in cm, like 160';

  @override
  String get healthTipsAiBadge => 'Gemini AI';

  @override
  String get healthTipsLoading => 'Preparing your tips...';

  @override
  String get healthTipsRefresh => 'New tips';

  @override
  String get healthTipsReadAloud => 'Read the tips aloud';

  @override
  String get healthTipsNote =>
      'General tips from AI based on your records, not medical advice. Ask your doctor before starting a new exercise.';

  @override
  String get healthTipsOffline =>
      'Gemini AI could not be reached, so these are simple tips. Tap New tips to try again.';

  @override
  String get healthTipsUrgentTitle => 'Please rest today';

  @override
  String healthTipsUrgent(String reading, String value) {
    return 'Your $reading ($value) is very high or very low. Do not exercise today. Sit down, rest and call your doctor or family now.';
  }

  @override
  String get healthTipCheckTitle => 'Measure again later';

  @override
  String get healthTipCheckDetail =>
      'One of your readings is outside the usual range. Rest, measure again later, and tell your family or doctor if it stays the same.';

  @override
  String get healthTipGoalTitle => 'Well done on your steps';

  @override
  String get healthTipGoalDetail =>
      'You reached your step goal. Rest now, or stand holding a chair and lift one foot for 10 seconds, to help your balance.';

  @override
  String get healthTipWalkTitle => 'Take a short, slow walk';

  @override
  String get healthTipWalkDetail =>
      'Walk slowly for 10 minutes, for example after a meal, in the morning or evening. Stop if you feel dizzy or out of breath.';

  @override
  String get healthTipStretchTitle => 'Stretch in your chair';

  @override
  String get healthTipStretchDetail =>
      'Sit in a firm chair. Slowly straighten each leg and roll your shoulders, 5 times each.';

  @override
  String get healthTipSleepTitle => 'Rest well tonight';

  @override
  String get healthTipSleepDetail =>
      'You slept less than 6 hours. Go to bed at the same time each night and avoid coffee or tea after lunch.';

  @override
  String get healthTipFoodTitle => 'Eat regular meals';

  @override
  String get healthTipFoodDetail =>
      'Have three meals a day with some vegetables, and choose drinks with less sugar.';

  @override
  String get healthTipWaterTitle => 'Drink some water';

  @override
  String get healthTipWaterDetail =>
      'Drink a glass of water every few hours, more on hot days, even if you do not feel thirsty.';

  @override
  String get watchTitle => 'Smart watch';

  @override
  String get watchSync => 'Sync now';

  @override
  String get watchNoData =>
      'Connected, but no heart rate or blood oxygen yet. Open your watch app (e.g. Mi Fitness) and sync it, then tap Sync now. New readings can take a few minutes to arrive.';

  @override
  String watchFrom(String app, String time) {
    return 'From $app · updated $time';
  }

  @override
  String watchUpdated(String time) {
    return 'Updated $time';
  }

  @override
  String get watchHeartRate => 'Heart rate';

  @override
  String watchBpm(String bpm) {
    return '$bpm bpm';
  }

  @override
  String watchMeasuredAt(String time) {
    return 'at $time';
  }

  @override
  String get watchResting => 'Resting';

  @override
  String watchRangeToday(String low, String high) {
    return 'Today $low–$high bpm';
  }

  @override
  String get watchOxygen => 'Blood oxygen';

  @override
  String watchPercent(String value) {
    return '$value %';
  }

  @override
  String get watchSleepStages => 'Last night';

  @override
  String get watchStageDeep => 'Deep';

  @override
  String get watchStageLight => 'Light';

  @override
  String get watchStageRem => 'REM';

  @override
  String get watchStageAwake => 'Awake';

  @override
  String get watchHeartHigh =>
      'Higher than usual. Rest, and call a doctor if you feel unwell.';

  @override
  String get watchHeartLow =>
      'Lower than usual. Call a doctor if you feel dizzy or weak.';

  @override
  String get watchOxygenLow =>
      'Low. Sit up, breathe slowly, and call a doctor if it stays below 94 %.';

  @override
  String highHeartRateTitle(int bpm) {
    return 'Your heart rate is very high: $bpm bpm';
  }

  @override
  String get highHeartRateBody =>
      'Sit down and rest. Your family has been told. If you feel chest pain, dizziness or shortness of breath, press SOS or call 999.';

  @override
  String caregiverAlertHighHeartRate(String name, String bpm) {
    return '$name\'s watch measured a very high heart rate ($bpm)';
  }

  @override
  String lowBloodOxygenTitle(int value) {
    return 'Your blood oxygen is low: $value%';
  }

  @override
  String get lowBloodOxygenBody =>
      'Sit up and breathe slowly. Your family has been told. If you feel breathless or confused, press SOS or call 999.';

  @override
  String caregiverAlertLowOxygen(String name, String value) {
    return '$name\'s watch measured low blood oxygen ($value)';
  }

  @override
  String get watchAlertsSwitch => 'Tell my family about worrying readings';

  @override
  String get watchAlertsSwitchHint =>
      'A heart rate of 130 bpm or more, or blood oxygen of 90% or less.';

  @override
  String watchReadingFrom(String time) {
    return 'From your watch at $time';
  }

  @override
  String get healthBloodOxygen => 'Blood oxygen';

  @override
  String get askHealthReadingVoice =>
      'Which reading, and what is the number? For example: my blood pressure is 130 over 85.';

  @override
  String get askSleepHoursVoice => 'How many hours did you sleep?';

  @override
  String get askMessageTextVoice => 'What should the message say?';

  @override
  String readingSavedVoice(String reading, String value) {
    return 'Saved your $reading: $value.';
  }

  @override
  String sleepSavedVoice(String hours) {
    return 'Saved $hours hours of sleep for last night.';
  }

  @override
  String get sleepNotSavedVoice =>
      'I could not save that sleep. Please add it on the Health page.';

  @override
  String get openingHealth => 'Opening your health page.';

  @override
  String get checkInDoneVoice =>
      'Thank you. Your family knows you are OK today.';

  @override
  String reminderDoneVoice(String title) {
    return 'Well done. $title is marked done.';
  }

  @override
  String get noReminderDueVoice => 'No reminder is waiting for you right now.';

  @override
  String get emergencyResolvedVoice =>
      'Glad you are safe. The emergency is over and your family can see it.';

  @override
  String messageSentVoice(String names) {
    return 'Message sent to $names.';
  }

  @override
  String get noOneToMessageVoice =>
      'You are not linked with any family member yet, so there is no one to message.';

  @override
  String get whoToMessageVoice => 'Who should I send it to?';

  @override
  String messageRecipientNotFoundVoice(String name) {
    return 'I could not find $name among your family.';
  }

  @override
  String get messageNotSentVoice =>
      'The message could not be sent. Please check the internet and try again.';

  @override
  String healthSummarySteps(String steps) {
    return 'You have walked $steps steps today.';
  }

  @override
  String healthSummarySleep(String hours, String minutes) {
    return 'Last night you slept $hours hours $minutes minutes.';
  }

  @override
  String healthSummaryReading(String reading, String value, String when) {
    return 'Your last $reading was $value, on $when.';
  }

  @override
  String healthSummaryWatch(String bpm, String time) {
    return 'Your watch heart rate was $bpm at $time.';
  }

  @override
  String get healthSummaryNothing =>
      'I have no health records for you yet. You can tell me a reading, like: my blood pressure is 130 over 85.';

  @override
  String confirmLogReading(String reading, String value) {
    return 'Save your $reading: $value?';
  }

  @override
  String get confirmLogReadingPlain => 'Save your health reading?';

  @override
  String confirmLogSleep(String hours) {
    return 'Save $hours hours of sleep for last night?';
  }

  @override
  String get confirmLogSleepPlain => 'Save your sleep for last night?';

  @override
  String get confirmHealthSummary => 'Tell you about your health today?';

  @override
  String get confirmOpenHealth => 'Open your health page?';

  @override
  String get confirmCheckIn => 'Check in that you are OK today?';

  @override
  String get confirmReminderDone => 'Mark your reminder as done?';

  @override
  String get confirmDailyPlan => 'Read your plan for today?';

  @override
  String get confirmCancelEmergency =>
      'Cancel the emergency because you are safe?';

  @override
  String confirmSendMessage(String text) {
    return 'Send \"$text\" to your family?';
  }

  @override
  String confirmSendMessageTo(String text, String name) {
    return 'Send \"$text\" to $name?';
  }

  @override
  String get confirmSendMessagePlain => 'Send a message to your family?';

  @override
  String get hcAllowReadings =>
      'Steps and sleep are connected. Allow heart rate and blood oxygen too, to see them here and alert your family about worrying readings.';

  @override
  String get callSwitchingToPhone => 'Not answered. Calling by phone now…';

  @override
  String get appointmentGoingButton => 'OK, I\'m going';

  @override
  String appointmentLaterButton(int minutes) {
    return 'Remind me in $minutes min';
  }

  @override
  String callPhoneFailed(String number) {
    return 'The phone app did not open. Please call $number.';
  }

  @override
  String get callPhoneTryAgain => 'Try again';

  @override
  String get callSwitchFailed =>
      'Could not switch. Please check the internet and try again.';

  @override
  String get checkAnswerSending => 'Sending your answer…';

  @override
  String get checkAnswerFailed =>
      'Your answer was not sent. Please check the internet and try again.';

  @override
  String get checkAnswerRetry => 'Send again';

  @override
  String get outingWaitingForLocation =>
      'Finding your location to share with your family…';

  @override
  String stepsFromEarlierSync(String time) {
    return 'From the last update at $time (could not update now)';
  }

  @override
  String reminderLate(String time) {
    return '$time late';
  }

  @override
  String hoursLabel(int hours) {
    return '$hours h';
  }
}
