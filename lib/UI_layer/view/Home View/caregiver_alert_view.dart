import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app_theme.dart';
import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Caregiver Home ViewModel/caregiver_home_viewmodel.dart';
import '../../viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import '../Messaging View/conversation_view.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Smart Reminder View/reminder_text.dart';
import 'caregiver_home_view.dart' show CallElderlyButton;
import 'widgets/alert_location_map.dart';

/// Opens the full alert page for one safety alert.
Future<void> openCaregiverAlertView(
  NavigatorState navigator,
  AlertDelivery alert,
) => navigator.push(
  MaterialPageRoute<void>(builder: (_) => CaregiverAlertView(alert: alert)),
);

/// One safety alert in full (design frame "Caregiver Alert"): what happened,
/// to whom and when, the location, and Acknowledge (FR1.14, FR4.14).
class CaregiverAlertView extends StatelessWidget {
  const CaregiverAlertView({super.key, required this.alert});

  /// The alert as it was opened; the latest copy is read from the home
  /// view model so acknowledging updates this page.
  final AlertDelivery alert;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final home = context.watch<CaregiverHomeViewModel>();
    final current =
        home.alerts
            .where(
              (a) =>
                  a.eventId == alert.eventId &&
                  a.caregiverLinkId == alert.caregiverLinkId,
            )
            .firstOrNull ??
        alert;
    final isOpen = !current.isAcknowledged && current.eventResolvedAt == null;
    final (colour, icon) = switch (current.eventType) {
      SafetyEventType.manualEmergency => (AppTheme.sosRed, Icons.sos_rounded),
      SafetyEventType.fallEmergency => (
        AppTheme.sosRed,
        Icons.personal_injury_rounded,
      ),
      SafetyEventType.safeZoneExit => (
        AppTheme.orangeDark,
        Icons.wrong_location_rounded,
      ),
      SafetyEventType.missedMedication => (
        AppTheme.orangeDark,
        Icons.medication_rounded,
      ),
      SafetyEventType.noCheckIn => (
        AppTheme.orangeDark,
        Icons.person_search_rounded,
      ),
      SafetyEventType.medicineRunningLow => (
        AppTheme.orangeDark,
        Icons.medication_liquid_rounded,
      ),
      SafetyEventType.lowBattery => (
        AppTheme.orangeDark,
        Icons.battery_alert_rounded,
      ),
      SafetyEventType.noMovement => (
        AppTheme.orangeDark,
        Icons.airline_seat_flat_rounded,
      ),
      SafetyEventType.highHeartRate => (
        AppTheme.sosRed,
        Icons.monitor_heart_rounded,
      ),
      SafetyEventType.lowBloodOxygen => (AppTheme.sosRed, Icons.air_rounded),
    };
    final headerColour = isOpen ? colour : AppTheme.safeGreen;
    final conversation = context
        .watch<MessagingViewModel>()
        .conversations
        .where((c) => c.link.linkId == current.caregiverLinkId)
        .firstOrNull;
    final acknowledgedAt = current.acknowledgedAt;
    final link = home.linkById(current.caregiverLinkId);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: headerColour,
        title: Text(l10n.alertDetailTitle),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // What happened, in the alert colour.
          Semantics(
            liveRegion: true,
            child: Container(
              color: headerColour,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isOpen ? icon : Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 52,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    CaregiverHomeViewModel.alertTitle(l10n, current),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTheme.displayFont,
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isOpen
                        ? l10n.alertNeedsAttention
                        : current.eventResolvedAt != null
                        ? l10n.alertMarkedSafe
                        : l10n.acknowledgedAtLabel(
                            ReminderText.time(context, acknowledgedAt!),
                          ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            InitialAvatar(
                              name: current.elderlyName,
                              userId: current.elderlyUserId,
                              color: AppTheme.navy,
                              radius: 30,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                current.elderlyName,
                                style: const TextStyle(
                                  fontFamily: AppTheme.displayFont,
                                  color: AppTheme.navy,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 28),
                        _Fact(
                          label: l10n.alertDetectedAtLabel,
                          value: ReminderText.when(
                            context,
                            current.triggeredAt,
                          ),
                          icon: Icons.schedule_rounded,
                        ),
                        const SizedBox(height: 14),
                        _Fact(
                          label: l10n.alertLocationLabel,
                          value: current.hasLocation
                              ? l10n.alertLocationShared
                              : l10n.noLocationLabel,
                          icon: Icons.place_rounded,
                        ),
                      ],
                    ),
                  ),
                ),
                // Calling first: the quickest way to check on them.
                if (link != null && link.elderlyPhone.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  // An emergency: the phone, which rings even when their
                  // app is closed or offline.
                  CallElderlyButton(link: link, height: 72, phoneFirst: true),
                ],
                // Where they were and, after a Safe-Zone exit, the zone.
                if (current.hasLocation) ...[
                  const SizedBox(height: 16),
                  AlertLocationMap(
                    alert: current,
                    onAttributionTap: home.openMapCopyright,
                    // After a Safe-Zone exit, and during an SOS or fall.
                    live: home.liveLocationOf(current.elderlyUserId),
                  ),
                ],
                const SizedBox(height: 16),
                if (current.hasLocation)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.navy,
                      minimumSize: const Size.fromHeight(64),
                    ),
                    onPressed: () => _openMap(context, current),
                    icon: const Icon(Icons.map_rounded),
                    label: Text(l10n.openLocationButton),
                  ),
                if (conversation != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(64),
                    ),
                    onPressed: () => openConversationView(
                      Navigator.of(context),
                      conversation,
                    ),
                    icon: const Icon(Icons.chat_rounded),
                    label: Text(l10n.messagesTitle),
                  ),
                ],
                if (!current.isAcknowledged) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.safeGreen,
                      minimumSize: const Size.fromHeight(72),
                    ),
                    onPressed: () async {
                      await home.acknowledge(current);
                      if (context.mounted) {
                        showAppSnackBar(context, l10n.alertAcknowledgedSnack);
                      }
                    },
                    icon: const Icon(Icons.done_all_rounded, size: 30),
                    label: Text(l10n.acknowledgeButton),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Opens the location in the phone's maps app (no map API key needed).
  Future<void> _openMap(BuildContext context, AlertDelivery alert) async {
    final opened = await context.read<CaregiverHomeViewModel>().openLocation(
      alert,
    );
    if (!opened && context.mounted) {
      showAppSnackBar(context, context.l10n.errorGeneric, isError: true);
    }
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppTheme.mutedText, size: 26),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: const TextStyle(
                  color: AppTheme.mutedText,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
