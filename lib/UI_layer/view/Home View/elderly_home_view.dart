import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import '../../viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import '../../viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import '../../viewmodel/Smart Reminder ViewModel/reminder_viewmodel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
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

    final name =
        context.watch<UserProfileViewModel>().preferredName ?? user?.name ?? '';
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final today = DateFormat.MMMMEEEEd(
      Localizations.localeOf(context).languageCode,
    ).format(DateTime.now());

    Widget sectionTitle(String text) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Text(text, style: textTheme.titleLarge),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            // Greeting header with today's date and the settings button.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        today,
                        style: textTheme.titleMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.homeGreeting(name),
                          style: textTheme.headlineMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  iconSize: 30,
                  style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
                  tooltip: l10n.settingsTitle,
                  icon: const Icon(Icons.settings_rounded),
                  onPressed: () => _open(const SettingsView()),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (due.isNotEmpty) ...[
              sectionTitle(l10n.dueNowTitle),
              for (final slot in due) DueReminderCard(slot: slot),
              const SizedBox(height: 12),
            ],
            // SOS on a soft red card, with the call to the primary contact.
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.scam.container,
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: SosHoldButton(
                        label: l10n.sosLabel,
                        hint: l10n.sosHoldHint,
                        onActivated: () {
                          // Reopens the view when an emergency is already
                          // active.
                          _openEmergencyView();
                          emergency.triggerManualSos();
                        },
                      ),
                    ),
                    if (primary != null) ...[
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () async {
                          final opened = await contacts.call(primary);
                          if (!opened && context.mounted) {
                            showAppSnackBar(
                              context,
                              l10n.dialFailed,
                              isError: true,
                            );
                          }
                        },
                        icon: const Icon(Icons.call_rounded),
                        label: Text(l10n.callPrimaryButton(primary.name)),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.safeGreen,
                          minimumSize: const Size.fromHeight(64),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (next != null) ...[
              const SizedBox(height: 16),
              NextReminderCard(
                slot: next,
                onTap: () => _open(const ReminderListView()),
              ),
            ],
            const SizedBox(height: 16),
            sectionTitle(l10n.homeActionsTitle),
            FeatureTileGrid(
              tiles: [
                FeatureTile(
                  icon: unread > 0
                      ? Icons.mark_chat_unread_rounded
                      : Icons.forum_rounded,
                  colors: AppTheme.messages,
                  label: l10n.tileMessages,
                  subtitle: unread > 0 ? l10n.unreadMessages(unread) : null,
                  badge: unread,
                  onTap: () => openMessagesView(Navigator.of(context)),
                ),
                FeatureTile(
                  icon: Icons.contacts_rounded,
                  colors: AppTheme.contacts,
                  label: l10n.tileContacts,
                  onTap: () => _open(const ContactListView()),
                ),
                FeatureTile(
                  icon: Icons.medication_rounded,
                  colors: AppTheme.reminders,
                  label: l10n.tileReminders,
                  onTap: () => _open(const ReminderListView()),
                ),
                FeatureTile(
                  icon: zone == null
                      ? Icons.share_location_rounded
                      : SafeZoneText.icon(
                          safeZone.status,
                          enabled: zone.monitoringEnabled,
                        ),
                  colors: AppTheme.safeZone,
                  label: l10n.tileSafeZone,
                  subtitle: zone == null
                      ? null
                      : SafeZoneText.status(context, zone, safeZone.status),
                  onTap: () =>
                      _open(SafeZoneView(elderlyUserId: user?.userId ?? '')),
                ),
                FeatureTile(
                  icon: emergency.fallDetectionEnabled
                      ? Icons.personal_injury_rounded
                      : Icons.personal_injury_outlined,
                  colors: AppTheme.fall,
                  label: l10n.tileFallDetection,
                  subtitle: emergency.fallDetectionEnabled
                      ? l10n.statusOn
                      : l10n.statusOff,
                  onTap: () => _open(const FallDetectionView()),
                ),
                FeatureTile(
                  icon: Icons.gpp_maybe_rounded,
                  colors: AppTheme.scam,
                  label: l10n.tileScamCheck,
                  onTap: () => openScamCheckView(Navigator.of(context)),
                ),
              ],
            ),
            // The well-being chat, kept apart from the voice assistant
            // (UC-03).
            _ChatCard(onTap: () => openChatbotView(Navigator.of(context))),
          ],
        ),
      ),
    );
  }
}

/// Gradient card that opens the well-being chat.
class _ChatCard extends StatelessWidget {
  const _ChatCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final highContrast = context.watch<UserProfileViewModel>().highContrast;
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: highContrast ? scheme.primary : null,
            gradient: highContrast
                ? null
                : const LinearGradient(
                    colors: AppTheme.chatGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                    ),
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.chatbotFab,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.chatbotCardSubtitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
