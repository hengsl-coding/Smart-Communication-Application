import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../Data_layer/repository/Contact Repository/contact.dart';
import '../Data_layer/repository/Message Repository/chat_message.dart';
import '../Data_layer/repository/Reminder Repository/reminder.dart';
import '../Data_layer/repository/Reminder Repository/reminder_model.dart';
import '../Data_layer/repository/User Repository/user.dart';
import '../UI_layer/viewmodel/Safe Zone ViewModel/safe_zone_problem.dart';
import '../UI_layer/viewmodel/form_validators.dart';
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
    FieldError.unlikelyPhone => l10n.errorUnlikelyPhone,
    FieldError.ownNumber => l10n.errorOwnNumber,
    FieldError.pastDateTime => l10n.errorPastDateTime,
    FieldError.locationRequired => l10n.errorLocationRequired,
  };
}

extension AuthErrorText on AuthError {
  String message(AppLocalizations l10n) => switch (this) {
    AuthError.emailInUse => l10n.errorEmailInUse,
    AuthError.phoneInUse => l10n.errorPhoneInUse,
    AuthError.invalidCredentials => l10n.errorInvalidCredentials,
    AuthError.weakPassword => l10n.errorWeakPassword,
    AuthError.network => l10n.errorNetwork,
    AuthError.notAvailable => l10n.errorPasswordResetUnavailable,
  };
}

extension ContactErrorText on ContactError {
  String message(AppLocalizations l10n) => switch (this) {
    ContactError.duplicatePhone => l10n.errorDuplicatePhone,
    ContactError.lastEmergencyContact => l10n.errorLastEmergencyContact,
    ContactError.notFound => l10n.errorGeneric,
  };
}

extension ReminderErrorText on ReminderError {
  String message(AppLocalizations l10n) => switch (this) {
    ReminderError.scheduleFailed => l10n.reminderScheduleFailed,
    ReminderError.notFound => l10n.reminderNotFound,
    ReminderError.snoozeUnavailable => l10n.reminderSnoozeUnavailable,
  };
}

extension ReminderCategoryText on ReminderCategory {
  String label(AppLocalizations l10n) => switch (this) {
    ReminderCategory.medication => l10n.categoryMedication,
    ReminderCategory.appointment => l10n.categoryAppointment,
    ReminderCategory.dailyTask => l10n.categoryDailyTask,
  };
}

extension SafeZoneProblemText on SafeZoneProblem {
  String message(AppLocalizations l10n) => switch (this) {
    SafeZoneProblem.permissionDenied ||
    SafeZoneProblem.permissionDeniedForever => l10n.locationPermissionRequired,
    SafeZoneProblem.serviceDisabled => l10n.locationServiceOff,
    SafeZoneProblem.inaccurateLocation => l10n.locationInaccurate,
    SafeZoneProblem.locationUnavailable => l10n.locationUnavailable,
  };
}

extension ChatMessagePreview on ChatMessage {
  /// The text to show in lists and notifications.
  String preview(AppLocalizations l10n) {
    final label = isPhoto
        ? l10n.photoPreview
        : isFile
        ? l10n.filePreview(attachmentName ?? '')
        : isVoice
        ? l10n.voicePreview(formatVoiceLength(audioDuration))
        : null;
    if (label == null) return messageText;
    return messageText.isEmpty ? label : '$label · $messageText';
  }

  /// What reading it aloud says first for a photo, file or voice message.
  String? spokenAttachment(AppLocalizations l10n) => isPhoto
      ? l10n.photoSpoken
      : isFile
      ? l10n.fileSpoken(attachmentName ?? '')
      : isVoice
      ? l10n.voiceSpoken('${audioDuration.inSeconds}')
      : null;
}

/// A voice message length as minutes and seconds, e.g. "0:07" or "1:45".
String formatVoiceLength(Duration length) {
  final seconds = length.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// The day shown above a conversation's messages, as in familiar chat
/// apps: "Today", "Yesterday", the weekday within the last week, then the
/// date (with the year once it is not this year).
String chatDayLabel(
  AppLocalizations l10n,
  String locale,
  DateTime day,
  DateTime now,
) {
  final date = DateTime(day.year, day.month, day.day);
  final today = DateTime(now.year, now.month, now.day);
  // Rounded, so a change to or from daylight saving time does not matter.
  final daysAgo = (today.difference(date).inHours / 24).round();
  if (daysAgo == 0) return l10n.chatToday;
  if (daysAgo == 1) return l10n.chatYesterday;
  if (daysAgo > 1 && daysAgo < 7) return DateFormat.EEEE(locale).format(day);
  if (day.year == now.year) return DateFormat.MMMMd(locale).format(day);
  return DateFormat.yMMMMd(locale).format(day);
}
