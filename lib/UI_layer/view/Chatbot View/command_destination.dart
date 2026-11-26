import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Voice Command ViewModel/voice_command_viewmodel.dart';
import '../../../l10n/l10n_extensions.dart';
import '../Contact Management View/contact_list_view.dart';
import '../Daily Health View/health_tab.dart';
import '../Feedback View/feedback_view.dart';
import '../../viewmodel/Feedback ViewModel/feedback_viewmodel.dart';
import '../Safe Zone View/safe_zone_view.dart';
import '../Scam Check View/scam_check_view.dart';
import '../Settings View/settings_view.dart';
import '../Smart Reminder View/reminder_form_view.dart';
import '../Smart Reminder View/reminder_list_view.dart';

/// Opens the screen a confirmed task asked for (OPEN_*, CREATE_REMINDER,
/// scam check, profile). An emergency opens its own screen.
void openCommandDestination(
  BuildContext context,
  CommandDestination destination,
) {
  final navigator = Navigator.of(context);
  final userId =
      context.read<AuthenticationViewModel>().currentUser?.userId ?? '';
  void push(Widget screen) =>
      navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
  switch (destination) {
    case CommandDestination.contacts:
      push(const ContactListView());
    case CommandDestination.health:
      push(
        Scaffold(
          appBar: AppBar(title: Text(context.l10n.healthTitle)),
          body: const SafeArea(child: HealthTab()),
        ),
      );
    case CommandDestination.reminders:
      push(const ReminderListView());
    case CommandDestination.safeZone:
      push(SafeZoneView(elderlyUserId: userId));
    case CommandDestination.newReminder:
      openReminderForm(
        context,
        elderlyUserId: userId,
        draft: context.read<VoiceCommandViewModel>().reminderDraft,
      );
    case CommandDestination.profile:
      push(const SettingsView());
    case CommandDestination.scamCheck:
      openScamCheckView(navigator);
    case CommandDestination.feedback:
      openFeedbackView(
        navigator,
        draft: context.read<VoiceCommandViewModel>().feedbackDraft,
        source: FeedbackSource.aiChat,
      );
    case CommandDestination.chatbot:
      // Already in the assistant.
      break;
  }
}
