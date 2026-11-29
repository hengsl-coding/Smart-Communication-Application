import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../Medical Card View/medical_card_view.dart';
import '../../../app_theme.dart';
import '../../../Data_layer/repository/Alert Delivery Repository/alert_delivery_model.dart';
import '../../../Data_layer/repository/Contact Repository/trusted_contact.dart';
import '../../../Data_layer/repository/Safety Event Repository/safety_event_model.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Medical Card ViewModel/medical_card_viewmodel.dart';
import '../../viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import '../../viewmodel/Emergency ViewModel/emergency_viewmodel.dart';
import '../Shared Widgets/app_snack_bar.dart';
import '../Smart Reminder View/reminder_text.dart';
import '../Shared Widgets/feature_widgets.dart';
import '../Shared Widgets/haptics.dart';

Future<void> openEmergencyView(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const EmergencyView()));

/// Full-screen emergency view, following [EmergencyViewModel.phase]:
/// the possible-fall countdown (Figure 4.5.2) and then the emergency status
/// (Figure 4.5.3). It closes itself when the emergency ends. Back is
/// blocked so the countdown cannot be dismissed by accident; the user
/// answers with "I am OK" or "I am safe now".
class EmergencyView extends StatefulWidget {
  const EmergencyView({super.key});

  @override
  State<EmergencyView> createState() => _EmergencyViewState();
}

class _EmergencyViewState extends State<EmergencyView> {
  late final EmergencyViewModel _emergency;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _emergency = context.read<EmergencyViewModel>()
      ..addListener(_closeWhenIdle);
    WidgetsBinding.instance.addPostFrameCallback((_) => _closeWhenIdle());
  }

  @override
  void dispose() {
    _emergency.removeListener(_closeWhenIdle);
    super.dispose();
  }

  void _closeWhenIdle() {
    if (_closing || !mounted || _emergency.phase != EmergencyPhase.idle) {
      return;
    }
    _closing = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final emergency = context.watch<EmergencyViewModel>();
    return PopScope(
      canPop: emergency.phase == EmergencyPhase.idle,
      child: switch (emergency.phase) {
        EmergencyPhase.confirmingFall => _PossibleFallScreen(emergency),
        EmergencyPhase.active ||
        EmergencyPhase.idle => _EmergencyStatusScreen(emergency),
      },
    );
  }
}

/// Background of the emergency screens.
const LinearGradient _emergencyGradient = LinearGradient(
  colors: [Color(0xFFD32F2F), Color(0xFF8E0000)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

/// Figure 4.5.2 (design frame 06): red header with the warning, the
/// question and the countdown; "I am OK" (green) and "Send Help Now" (red)
/// pinned at the bottom so they are never scrolled out of reach, even with
/// very large text; and who will be notified.
class _PossibleFallScreen extends StatelessWidget {
  const _PossibleFallScreen(this.emergency);

  final EmergencyViewModel emergency;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    const onRed = Colors.white;
    final seconds = emergency.secondsRemaining;
    final primary = context.watch<ContactListViewModel>().primaryContact;

    return Scaffold(
      backgroundColor: AppTheme.sosSurface,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // Red header.
                Container(
                  color: AppTheme.sosRed,
                  padding: EdgeInsets.fromLTRB(
                    24,
                    MediaQuery.paddingOf(context).top + 24,
                    24,
                    24,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.warning_amber_rounded,
                          size: 52,
                          color: onRed,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.possibleFallTitle,
                        textAlign: TextAlign.center,
                        style: textTheme.headlineMedium?.copyWith(color: onRed),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.possibleFallQuestion,
                        textAlign: TextAlign.center,
                        style: textTheme.titleLarge?.copyWith(
                          color: onRed,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Countdown pill.
                      Semantics(
                        liveRegion: true,
                        label: '$seconds ${l10n.countdownSecondsLabel}',
                        excludeSemantics: true,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(10, 10, 20, 10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radius,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox.square(
                                dimension: 64,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    CircularProgressIndicator(
                                      value:
                                          seconds /
                                          EmergencyViewModel
                                              .fallConfirmationSeconds,
                                      strokeWidth: 5,
                                      color: onRed,
                                      backgroundColor: Colors.white24,
                                    ),
                                    Center(
                                      child: Text(
                                        '$seconds',
                                        style: const TextStyle(
                                          fontFamily: AppTheme.displayFont,
                                          color: onRed,
                                          fontSize: 26,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),
                              Flexible(
                                child: Text(
                                  l10n.countdownSecondsLabel,
                                  style: const TextStyle(
                                    color: onRed,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (primary != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            InitialAvatar(
                              name: primary.name,
                              color: AppTheme.tealDark,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    primary.name,
                                    style: textTheme.titleMedium,
                                  ),
                                  Text(
                                    l10n.fallWillNotify(
                                      primary.relationshipLabel,
                                    ),
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: AppTheme.mutedText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.safeGreen,
                      foregroundColor: onRed,
                      minimumSize: const Size.fromHeight(80),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusLarge,
                        ),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    onPressed: () {
                      Haptics.confirm();
                      // Shown before the view closes itself.
                      showAppSnackBar(context, l10n.emergencyCancelledMessage);
                      emergency.confirmSafe();
                    },
                    icon: const Icon(Icons.check_circle, size: 36),
                    label: Text(l10n.iAmOkButton),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.sosRed,
                      foregroundColor: onRed,
                      minimumSize: const Size.fromHeight(76),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusLarge,
                        ),
                        side: const BorderSide(
                          color: Color(0xFFFF8A80),
                          width: 3,
                        ),
                      ),
                      textStyle: const TextStyle(
                        fontFamily: AppTheme.displayFont,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    onPressed: () {
                      Haptics.alarm();
                      emergency.sendHelpNow();
                    },
                    icon: const Icon(Icons.sos, size: 32),
                    label: Text(l10n.sendHelpNowButton),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Figure 4.5.3: what was recorded, the primary contact to call and the
/// remote-alert state. It never claims that help is on the way.
class _EmergencyStatusScreen extends StatelessWidget {
  const _EmergencyStatusScreen(this.emergency);

  final EmergencyViewModel emergency;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final event = emergency.event;
    final primary = emergency.primaryContact;
    final others = emergency.emergencyContacts.skip(1).toList();

    final ready = !emergency.isProcessing && event != null;
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Red header with the emergency state.
          Container(
            decoration: const BoxDecoration(
              gradient: _emergencyGradient,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(AppTheme.radiusLarge + 8),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.paddingOf(context).top + 16,
              20,
              24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.sos_rounded,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.emergencyTitle,
                          style: textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (ready) ...[
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      emergency.type == SafetyEventType.fallEmergency
                          ? l10n.fallEmergencyActivatedMessage
                          : l10n.emergencyActivatedMessage,
                      style: textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!ready) ...[
                    const SizedBox(height: 32),
                    const Center(child: CircularProgressIndicator()),
                    const SizedBox(height: 16),
                    Text(
                      l10n.emergencyProcessing,
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium,
                    ),
                  ] else ...[
                    SectionHeader(
                      l10n.emergencyStatusTitle,
                      icon: Icons.fact_check_rounded,
                    ),
                    GroupCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      children: [
                        _StatusLine(
                          icon: Icons.check_circle,
                          color: AppTheme.safeGreen,
                          text: l10n.emergencyRecordedAt(
                            ReminderText.time(context, event.triggeredAt),
                          ),
                        ),
                        _StatusLine(
                          icon: event.hasLocation
                              ? Icons.location_on
                              : Icons.location_off,
                          color: event.hasLocation
                              ? AppTheme.safeGreen
                              : Theme.of(context).colorScheme.error,
                          text: event.hasLocation
                              ? l10n.emergencyLocationSaved
                              : switch (emergency.locationProblem) {
                                  EmergencyLocationProblem.permissionMissing =>
                                    l10n.emergencyLocationPermissionMissing,
                                  EmergencyLocationProblem.serviceDisabled =>
                                    l10n.emergencyLocationServiceOff,
                                  _ => l10n.emergencyLocationUnavailable,
                                },
                        ),
                        ..._alertLines(context, emergency),
                      ],
                    ),
                    if (emergency.escalation != EmergencyEscalation.none) ...[
                      const SizedBox(height: 16),
                      _EscalationCard(emergency),
                    ],
                    // No internet needed: a text to every emergency contact.
                    if (emergency.emergencyContacts.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _SmsButton(emergency),
                    ],
                    // For paramedics: allergies, medicines, blood type.
                    if (context
                        .watch<MedicalCardViewModel>()
                        .hasInformation) ...[
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.sosRed,
                          side: const BorderSide(
                            color: AppTheme.sosRed,
                            width: 2,
                          ),
                          minimumSize: const Size.fromHeight(64),
                        ),
                        onPressed: () =>
                            openMedicalCardView(Navigator.of(context)),
                        icon: const Icon(Icons.medical_information_rounded),
                        label: Text(context.l10n.medicalShowButton),
                      ),
                    ],
                    if (primary == null) ...[
                      const SizedBox(height: 16),
                      Text(
                        l10n.emergencyNoContact,
                        style: textTheme.titleMedium,
                      ),
                    ] else ...[
                      SectionHeader(
                        l10n.emergencyPrimaryContactTitle,
                        icon: Icons.call_rounded,
                      ),
                      _CallButton(contact: primary, isPrimary: true),
                    ],
                    if (others.isNotEmpty) ...[
                      SectionHeader(
                        l10n.emergencyOtherContactsTitle,
                        icon: Icons.contacts_rounded,
                      ),
                      for (final contact in others) ...[
                        const SizedBox(height: 8),
                        _CallButton(contact: contact, isPrimary: false),
                      ],
                    ],
                    const SizedBox(height: 24),
                    if (emergency.isAlarmPlaying) ...[
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(64),
                        ),
                        onPressed: emergency.stopAlarm,
                        icon: const Icon(Icons.volume_off),
                        label: Text(l10n.stopAlarmButton),
                      ),
                      const SizedBox(height: 12),
                    ],
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(64),
                      ),
                      onPressed: () {
                        Haptics.confirm();
                        emergency.resolve();
                      },
                      icon: const Icon(Icons.verified_user),
                      label: Text(l10n.imSafeNowButton),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Remote alert state per caregiver (Figure 4.5.3). Submission is shown
/// separately from acknowledgement, and nothing says help is on the way
/// before a caregiver acknowledges.
List<Widget> _alertLines(BuildContext context, EmergencyViewModel emergency) {
  final l10n = context.l10n;
  final muted = Theme.of(context).colorScheme.outline;
  if (!emergency.cloudAlertsAvailable) {
    return [
      _StatusLine(
        icon: Icons.cloud_off,
        color: muted,
        text: l10n.emergencyAlertNotSent,
      ),
    ];
  }
  if (!emergency.deliveryStatusKnown) {
    return [
      _StatusLine(
        icon: Icons.cloud_upload_outlined,
        color: muted,
        text: l10n.alertSending,
      ),
    ];
  }
  if (emergency.deliveries.isEmpty) {
    return [
      _StatusLine(
        icon: Icons.notifications_off,
        color: muted,
        text: l10n.alertNoLinkedCaregivers,
      ),
    ];
  }
  return [
    for (final d in emergency.deliveries)
      switch (d.deliveryStatus) {
        DeliveryStatus.pending => _StatusLine(
          icon: Icons.schedule_send,
          color: muted,
          text: l10n.alertStatusPending(d.caregiverName),
        ),
        DeliveryStatus.submitted => _StatusLine(
          icon: Icons.mark_email_read,
          color: Theme.of(context).colorScheme.primary,
          text: l10n.alertStatusSubmitted(d.caregiverName),
        ),
        DeliveryStatus.failed => _StatusLine(
          icon: Icons.error,
          color: Theme.of(context).colorScheme.error,
          text: l10n.alertStatusFailed(d.caregiverName),
        ),
        DeliveryStatus.acknowledged => _StatusLine(
          icon: Icons.verified,
          color: AppTheme.safeGreen,
          text: l10n.alertStatusAcknowledged(d.caregiverName),
        ),
      },
  ];
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({required this.contact, required this.isPrimary});

  final TrustedContact contact;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Future<void> call() async {
      // A PulseChat call when they have a linked account and there is
      // internet (it rings in their app); a short ring, then the phone
      // line by itself. Otherwise straight to the phone line.
      final opened = await context.read<ContactListViewModel>().call(
        contact,
        emergency: true,
      );
      if (!opened && context.mounted) {
        showAppSnackBar(context, l10n.dialFailed, isError: true);
      }
    }

    final label = Text(l10n.callPrimaryButton(contact.name));
    if (!isPrimary) {
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(64)),
        onPressed: call,
        icon: const Icon(Icons.call),
        label: label,
      );
    }
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.safeGreen,
        minimumSize: const Size.fromHeight(80),
        textStyle: const TextStyle(
          fontFamily: AppTheme.displayFont,
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
      ),
      onPressed: call,
      icon: const Icon(Icons.call, size: 32),
      label: label,
    );
  }
}

/// Nobody has acknowledged the emergency: the next step, shown first and
/// in red (calling the next contact, then 999).
class _EscalationCard extends StatelessWidget {
  const _EscalationCard(this.emergency);

  final EmergencyViewModel emergency;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final next = emergency.nextContact;
    final call999 =
        emergency.escalation == EmergencyEscalation.callEmergencyServices;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.sosRed.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          border: Border.all(color: AppTheme.sosRed, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.notification_important_rounded,
                  color: AppTheme.sosRed,
                  size: 32,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.escalationTitle,
                    style: const TextStyle(
                      fontFamily: AppTheme.displayFont,
                      color: AppTheme.sosRed,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (call999)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.sosRed,
                  minimumSize: const Size.fromHeight(80),
                  textStyle: const TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                onPressed: () async {
                  final opened = await emergency.callEmergencyServices();
                  if (!opened && context.mounted) {
                    showAppSnackBar(context, l10n.dialFailed, isError: true);
                  }
                },
                icon: const Icon(Icons.local_hospital_rounded, size: 32),
                label: Text(l10n.escalationCall999Button),
              ),
            if (next != null) ...[
              if (call999) const SizedBox(height: 10),
              _CallButton(contact: next, isPrimary: !call999),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Send SOS by SMS": the SMS app opens with the message and location for
/// every emergency contact. Filled in when the cloud alert cannot be sent.
class _SmsButton extends StatelessWidget {
  const _SmsButton(this.emergency);

  final EmergencyViewModel emergency;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Future<void> send() async {
      final opened = await emergency.sendSmsToContacts();
      if (!opened && context.mounted) {
        showAppSnackBar(context, l10n.sosSmsFailed, isError: true);
      }
    }

    final noCloud =
        !emergency.cloudAlertsAvailable ||
        (emergency.deliveryStatusKnown && emergency.deliveries.isEmpty);
    const icon = Icon(Icons.sms_rounded);
    final label = Text(l10n.sosSmsButton);
    if (noCloud) {
      return FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.navy,
          minimumSize: const Size.fromHeight(64),
        ),
        onPressed: send,
        icon: icon,
        label: label,
      );
    }
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(64)),
      onPressed: send,
      icon: icon,
      label: label,
    );
  }
}
