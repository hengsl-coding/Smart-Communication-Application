import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../Data_layer/repository/Command Repository/action_request.dart';
import '../../../Data_layer/repository/Command Repository/action_result.dart';
import '../../../app_theme.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import '../../viewmodel/Voice Command ViewModel/voice_command_viewmodel.dart';
import '../../viewmodel/Speech Input ViewModel/speech_input_viewmodel.dart';
import '../Contact Management View/contact_list_view.dart';
import '../Safe Zone View/safe_zone_view.dart';
import '../Smart Reminder View/reminder_form_view.dart';
import '../Settings View/settings_view.dart';
import '../Chatbot View/chatbot_view.dart';
import '../Scam Check View/scam_check_view.dart';
import '../Speech Input View/speech_input_panel.dart';
import '../../viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';
import '../Smart Reminder View/reminder_list_view.dart';
import '../Shared Widgets/feature_widgets.dart';

/// Opens the voice assistant unless it is already showing. [say] runs a
/// phrase straight away, as if the user had said it (voice tip cards).
void openVoiceCommandView(NavigatorState navigator, {String? say}) {
  if (VoiceCommandView._isOpen) return;
  navigator.push(
    MaterialPageRoute<void>(builder: (_) => VoiceCommandView(say: say)),
  );
}

/// Global voice assistant (FR6.1 – FR6.6). Speech recognition belongs to the
/// AI subsystem; until it is integrated the user types or picks what they
/// would say, and the simulated AI subsystem turns it into an action.
class VoiceCommandView extends StatefulWidget {
  const VoiceCommandView({super.key, this.say});

  /// A phrase to run as soon as the screen opens.
  final String? say;

  static bool _isOpen = false;

  /// Whether this screen is the top one; the app-wide voice command bar
  /// would do nothing here, so it is hidden.
  static final ValueNotifier<bool> isOnTop = ValueNotifier(false);

  @override
  State<VoiceCommandView> createState() => _VoiceCommandViewState();
}

class _VoiceCommandViewState extends State<VoiceCommandView> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    VoiceCommandView._isOpen = true;
    context.read<VoiceCommandViewModel>().reset();
    context.read<SpeechInputViewModel>().clearResult();
    final say = widget.say;
    if (say != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _submit(say);
      });
    }
  }

  @override
  void dispose() {
    VoiceCommandView._isOpen = false;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => VoiceCommandView.isOnTop.value = false,
    );
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit(String text) async {
    if (text.trim().isEmpty) return;
    final viewModel = context.read<VoiceCommandViewModel>();
    _controller.clear();
    FocusScope.of(context).unfocus();
    final result = await viewModel.submitUtterance(text);
    if (result != null) _afterResult(viewModel, result);
  }

  /// Opens the screen an OPEN_* / CREATE_REMINDER action asked for, and
  /// leaves once an emergency has started (its own screen takes over).
  void _afterResult(VoiceCommandViewModel viewModel, ActionResult result) {
    if (!mounted) return;
    final navigator = Navigator.of(context);
    final userId =
        context.read<AuthenticationViewModel>().currentUser?.userId ?? '';
    final destination = viewModel.takeDestination();
    if (destination == null) {
      final route = ModalRoute.of(context);
      if (route != null &&
          result.isSuccess &&
          result.actionName == ActionCode.triggerEmergency.wireName) {
        // The emergency view is already on top; remove only this screen.
        navigator.removeRoute(route);
      }
      return;
    }
    navigator.pop();
    void push(Widget screen) =>
        navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
    switch (destination) {
      case CommandDestination.contacts:
        push(const ContactListView());
      case CommandDestination.reminders:
        push(const ReminderListView());
      case CommandDestination.safeZone:
        push(SafeZoneView(elderlyUserId: userId));
      case CommandDestination.newReminder:
        openReminderForm(
          navigator.context,
          elderlyUserId: userId,
          draft: viewModel.reminderDraft,
        );
      case CommandDestination.profile:
        push(const SettingsView());
      case CommandDestination.chatbot:
        openChatbotView(navigator, opening: viewModel.lastUtterance);
      case CommandDestination.scamCheck:
        openScamCheckView(navigator);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onTop = ModalRoute.of(context)?.isCurrent ?? false;
    if (VoiceCommandView.isOnTop.value != onTop) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) VoiceCommandView.isOnTop.value = onTop;
      });
    }
    final l10n = context.l10n;
    final viewModel = context.watch<VoiceCommandViewModel>();
    final textTheme = Theme.of(context).textTheme;
    final examples = [
      ...context.watch<UserProfileViewModel>().commonCommands,
      l10n.exampleCallDaughter,
      l10n.exampleCheckSafeZone,
      l10n.exampleCreateReminder,
      l10n.exampleNextReminder,
      l10n.exampleOpenContacts,
      l10n.exampleSpeakSlower,
      l10n.exampleRepeat,
      l10n.exampleHelp,
      // Not a task: shows that feelings go on to the well-being chat
      // (CHATBOT_INTENT → OPEN_CHATBOT, Heng Ch. 3 Table 3.2).
      l10n.chatbotQuickLonely,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.voiceAssistantTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FeatureBanner(
            colors: AppTheme.voice,
            icon: Icons.record_voice_over_rounded,
            text: l10n.voiceSimulatorNote,
          ),
          const SizedBox(height: 16),
          SpeechInputPanel(onRecognised: _submit),
          const SizedBox(height: 16),
          Text(l10n.orTypeCommand, style: textTheme.bodyMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  enabled: !viewModel.isBusy,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _submit,
                  decoration: InputDecoration(
                    hintText: l10n.voiceCommandHint,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.mic),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                iconSize: 32,
                tooltip: l10n.sendCommandButton,
                onPressed: viewModel.isBusy
                    ? null
                    : () => _submit(_controller.text),
                icon: const Icon(Icons.send),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (viewModel.isBusy) const LinearProgressIndicator(),
          if (viewModel.awaitingEmergencyConfirmation)
            _EmergencyConfirmation(viewModel)
          else if (viewModel.lastResult != null)
            _ResultCard(
              viewModel: viewModel,
              onChoice: (index) async {
                final result = await viewModel.chooseOption(index);
                if (result != null) _afterResult(viewModel, result);
              },
            ),
          const SizedBox(height: 16),
          Text(l10n.tryExamplesTitle, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final example in examples)
                // A button rather than a chip so long phrases can wrap.
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: viewModel.isBusy ? null : () => _submit(example),
                  child: Text(example),
                ),
            ],
          ),
          // The JSON exchanged with the AI subsystem is for testing and
          // demonstrations; the installed (release) app does not show it.
          if (viewModel.lastResult != null && !kReleaseMode) ...[
            const SizedBox(height: 16),
            _IntegrationDetails(viewModel),
          ],
        ],
      ),
    );
  }
}

class _EmergencyConfirmation extends StatelessWidget {
  const _EmergencyConfirmation(this.viewModel);

  final VoiceCommandViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      color: AppTheme.sosRed,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.emergencyConfirmQuestion,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.sosRed,
                minimumSize: const Size.fromHeight(72),
              ),
              onPressed: () => viewModel.confirmEmergency(true),
              icon: const Icon(Icons.sos, size: 32),
              label: Text(l10n.yesGetHelpButton),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white, width: 2),
                minimumSize: const Size.fromHeight(64),
              ),
              onPressed: () => viewModel.confirmEmergency(false),
              icon: const Icon(Icons.close),
              label: Text(l10n.noCancelButton),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.viewModel, required this.onChoice});

  final VoiceCommandViewModel viewModel;
  final void Function(int index) onChoice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final result = viewModel.lastResult!;
    final scheme = Theme.of(context).colorScheme;
    final (icon, color) = switch (result.status) {
      ActionStatus.success => (Icons.check_circle, AppTheme.safeGreen),
      ActionStatus.clarification => (Icons.help, scheme.primary),
      ActionStatus.cancelled => (Icons.cancel, scheme.outline),
      ActionStatus.failure => (Icons.error, scheme.error),
    };
    final isCall = result.actionName == ActionCode.callContact.wireName;
    final utterance = viewModel.lastUtterance;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (utterance != null) ...[
              // Design: "YOU SAID" box with the words in quotes.
              Semantics(
                label: l10n.youSaid(utterance),
                excludeSemantics: true,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.youSaidLabel.toUpperCase(),
                        style: const TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '"$utterance"',
                        style: const TextStyle(
                          color: AppTheme.navy,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: color, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      result.message,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              ],
            ),
            for (final (index, option) in result.options.indexed) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                onPressed: viewModel.isBusy ? null : () => onChoice(index),
                child: Text(isCall ? l10n.callPrimaryButton(option) : option),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The JSON exchanged with the AI subsystem, for integration testing.
class _IntegrationDetails extends StatelessWidget {
  const _IntegrationDetails(this.viewModel);

  final VoiceCommandViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const encoder = JsonEncoder.withIndent('  ');
    final request = viewModel.lastRequest;
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(fontFamily: 'monospace');
    return Card(
      child: ExpansionTile(
        title: Text(l10n.integrationDetailsTitle),
        childrenPadding: const EdgeInsets.all(16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (viewModel.lastIntent case final intent?) ...[
            Text(l10n.recognisedIntentLabel),
            SelectableText(
              '${intent.category.code} → ${intent.actionCode}\n'
              'confidence ${(intent.confidence * 100).round()}%'
              '${intent.matchedPhrases.isEmpty ? '' : '\nmatched: ${intent.matchedPhrases.join(', ')}'}',
              style: style,
            ),
            const SizedBox(height: 12),
          ],
          if (request != null) ...[
            Text(l10n.requestFromAiLabel),
            SelectableText(encoder.convert(request.toJson()), style: style),
            const SizedBox(height: 12),
          ],
          Text(l10n.resultToAiLabel),
          SelectableText(
            encoder.convert(viewModel.lastResult!.toJson()),
            style: style,
          ),
        ],
      ),
    );
  }
}
