import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import '../../viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../Chatbot View/chatbot_view.dart';
import '../Contact Management View/contact_list_view.dart';
import '../Scam Check View/scam_check_view.dart';
import '../Messaging View/messages_view.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../Emergency View/emergency_view.dart';
import '../Emergency View/fall_detection_view.dart';
import '../Safe Zone View/safe_zone_text.dart';
import '../Safe Zone View/safe_zone_view.dart';
import '../Settings View/settings_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Smart Reminder View/reminder_alert_view.dart';
import '../Smart Reminder View/reminder_list_view.dart';
import '../Smart Reminder View/widgets/due_reminder_card.dart';
import '../Smart Reminder View/widgets/next_reminder_card.dart';
import '../Voice Command View/voice_command_view.dart';
import 'widgets/feature_tile.dart';
import 'widgets/sos_hold_button.dart';

class ElderlyHomeView extends StatefulWidget {
  const ElderlyHomeView({super.key});

  @override
  State<ElderlyHomeView> createState() => _ElderlyHomeViewState();
}

class _ElderlyHomeViewState extends State<ElderlyHomeView> {
  late final ReminderViewModel _reminders;
  late final EmergencyViewModel _emergency;
  bool _isEmergencyViewOpen = false;

  @override
  void initState() {
    super.initState();
    // Open the reminder the user tapped in a notification.
    _reminders = context.read<ReminderViewModel>()
      ..addListener(_openPendingAlert);
    // A possible fall or an SOS opens the emergency view from any screen.
    _emergency = context.read<EmergencyViewModel>()
      ..addListener(_openEmergencyView);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openPendingAlert();
      _openEmergencyView();
    });
  }

  @override
  void dispose() {
    _reminders.removeListener(_openPendingAlert);
    _emergency.removeListener(_openEmergencyView);
    super.dispose();
  }

  void _openEmergencyView() {
    if (!mounted ||
        _isEmergencyViewOpen ||
        _emergency.phase == EmergencyPhase.idle) {
      return;
    }
    _isEmergencyViewOpen = true;
    openEmergencyView(context).whenComplete(() => _isEmergencyViewOpen = false);
  }

  void _openPendingAlert() {
    if (!mounted || _reminders.pendingAlert == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final slot = _reminders.takePendingAlert();
      if (slot != null && mounted) openReminderAlert(context, slot);
    });
  }

  void _open(Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthenticationViewModel>().currentUser;
    final contacts = context.watch<ContactListViewModel>();
    final reminders = context.watch<ReminderViewModel>();
    final safeZone = context.watch<SafeZoneViewModel>();
    final emergency = context.watch<EmergencyViewModel>();
    final unread = context.watch<MessagingViewModel>().unreadCount;
    final zone = safeZone.zone;
    final primary = contacts.primaryContact;
    final next = reminders.nextUpcoming;
    final due = reminders.dueNow;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeGreeting(user?.name ?? '')),
        actions: [
          IconButton(
            iconSize: 32,
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings),
            onPressed: () => _open(const SettingsView()),
          ),
        ],
      ),
      // The well-being chat, separate from the voice assistant (UC-03).
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'chatbot',
        onPressed: () => openChatbotView(Navigator.of(context)),
        icon: const Icon(Icons.chat_bubble, size: 28),
        label: Text(l10n.chatbotFab),
      ),
      body: SafeArea(
        child: ListView(
          // Room for the chat button below the last tiles.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            if (due.isNotEmpty) ...[
              Text(
                l10n.dueNowTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              for (final slot in due) DueReminderCard(slot: slot),
              const SizedBox(height: 16),
            ],
            Center(
              child: SosHoldButton(
                label: l10n.sosLabel,
                hint: l10n.sosHoldHint,
                onActivated: () {
                  // Reopens the view when an emergency is already active.
                  _openEmergencyView();
                  emergency.triggerManualSos();
                },
              ),
            ),
            if (primary != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () async {
                  final opened = await contacts.call(primary);
                  if (!opened && context.mounted) {
                    showAppSnackBar(context, l10n.dialFailed, isError: true);
                  }
                },
                icon: const Icon(Icons.call),
                label: Text(l10n.callPrimaryButton(primary.name)),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.safeGreen,
                  minimumSize: const Size.fromHeight(64),
                ),
              ),
            ],
            if (next != null) ...[
              const SizedBox(height: 16),
              NextReminderCard(
                slot: next,
                onTap: () => _open(const ReminderListView()),
              ),
            ],
            const SizedBox(height: 24),
            FeatureTileGrid(
              tiles: [
                FeatureTile(
                  icon: unread > 0 ? Icons.mark_chat_unread : Icons.forum,
                  label: l10n.tileMessages,
                  subtitle: unread > 0 ? l10n.unreadMessages(unread) : null,
                  onTap: () => openMessagesView(Navigator.of(context)),
                ),
                FeatureTile(
                  icon: Icons.contacts,
                  label: l10n.tileContacts,
                  onTap: () => _open(const ContactListView()),
                ),
                FeatureTile(
                  icon: Icons.medication,
                  label: l10n.tileReminders,
                  onTap: () => _open(const ReminderListView()),
                ),
                FeatureTile(
                  icon: zone == null
                      ? Icons.share_location
                      : SafeZoneText.icon(
                          safeZone.status,
                          enabled: zone.monitoringEnabled,
                        ),
                  label: l10n.tileSafeZone,
                  subtitle: zone == null
                      ? null
                      : SafeZoneText.status(context, zone, safeZone.status),
                  onTap: () =>
                      _open(SafeZoneView(elderlyUserId: user?.userId ?? '')),
                ),
                FeatureTile(
                  icon: emergency.fallDetectionEnabled
                      ? Icons.personal_injury
                      : Icons.personal_injury_outlined,
                  label: l10n.tileFallDetection,
                  subtitle: emergency.fallDetectionEnabled
                      ? l10n.statusOn
                      : l10n.statusOff,
                  onTap: () => _open(const FallDetectionView()),
                ),
                FeatureTile(
                  icon: Icons.gpp_maybe,
                  label: l10n.tileScamCheck,
                  onTap: () => openScamCheckView(Navigator.of(context)),
                ),
                FeatureTile(
                  icon: Icons.record_voice_over,
                  label: l10n.tileVoice,
                  onTap: () => openVoiceCommandView(Navigator.of(context)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
