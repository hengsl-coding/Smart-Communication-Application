import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_dependencies.dart';
import 'UI_layer/view/Shared Widgets/app_theme.dart';
import 'l10n/app_localizations.dart';

import 'Data_layer/repository/User Repository/user_account.dart';

import 'UI_layer/viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import 'UI_layer/viewmodel/Language ViewModel/language_viewmodel.dart';
import 'UI_layer/viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import 'UI_layer/viewmodel/Safe Zone ViewModel/safe_zone_viewmodel.dart';
import 'UI_layer/viewmodel/Voice Assistance ViewModel/voice_assistance_viewmodel.dart';
import 'UI_layer/viewmodel/Cloud Sync ViewModel/cloud_sync_viewmodel.dart';
import 'UI_layer/viewmodel/User Profile ViewModel/user_profile_viewmodel.dart';

import 'UI_layer/view/Language Selection View/language_selection_view.dart';
import 'UI_layer/view/Authentication Login View/login_view.dart';
import 'UI_layer/view/Authentication Login View/verify_email_view.dart';
import 'UI_layer/view/Privacy View/privacy_views.dart';
import 'UI_layer/viewmodel/Privacy ViewModel/privacy_viewmodel.dart';
import 'UI_layer/viewmodel/Tutorial ViewModel/tutorial_viewmodel.dart';
import 'UI_layer/view/Tutorial View/tutorial_view.dart';
import 'UI_layer/view/Contact Management View/safety_setup_view.dart';
import 'UI_layer/view/Home View/elderly_home_view.dart';
import 'UI_layer/view/Chatbot View/caregiver_chat_view.dart';
import 'UI_layer/view/Chatbot View/chatbot_view.dart';
import 'UI_layer/viewmodel/Wake Word ViewModel/wake_word_viewmodel.dart';
import 'UI_layer/view/Messaging View/conversation_view.dart';
import 'UI_layer/viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import 'UI_layer/viewmodel/Call ViewModel/call_viewmodel.dart';
import 'UI_layer/view/Call View/call_view.dart';
import 'UI_layer/view/Home View/caregiver_home_view.dart';
import 'UI_layer/view/Safe Zone View/safe_zone_intro_view.dart';
import 'UI_layer/view/Voice Assistance View/speaking_banner.dart';
import 'UI_layer/view/Shared Widgets/skeleton.dart';
import 'l10n/l10n_extensions.dart';
import 'UI_layer/viewmodel/view_model_factory.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await AppDependencies.initialise();
  // Coming back to the app counts as using it (well-being summary), and
  // "Hi Po" listens only while the app is on screen.
  final wakeWord = dependencies.wakeWordViewModel;
  _lifecycle = AppLifecycleListener(
    onResume: () {
      dependencies.wellbeingSharingViewModel.markActive();
      dependencies.checkInViewModel.noteActivity();
      dependencies.phoneWatchViewModel.noteMoved();
      unawaited(dependencies.morningBriefingViewModel.maybeBrief());
      // Fresh smart-watch readings (and their alerts) on coming back.
      unawaited(dependencies.dailyHealthViewModel.appResumed());
      dependencies.screenTimeViewModel.appResumed();
      // The phone clock may have been changed meanwhile: reminders are
      // set again from the time now, so none waits for the wrong day.
      unawaited(dependencies.reminderViewModel.rescheduleNotifications());
      wakeWord.setAppVisible(true);
    },
    onInactive: () => wakeWord.setAppVisible(false),
    onHide: () => wakeWord.setAppVisible(false),
    onPause: () => wakeWord.setAppVisible(false),
  );
  // A conversation can record voice messages, and a call uses the
  // microphone: "Hi Po" pauses for both.
  final calls = dependencies.callViewModel;
  void micBusy() => wakeWord.setMicBusy(
    ConversationView.isOnTop.value || calls.usesMicrophone,
  );
  ConversationView.isOnTop.addListener(micBusy);
  calls.addListener(micBusy);
  unawaited(wakeWord.initialise());
  runApp(SmartCommunicationApp(dependencies: dependencies));
}

/// Lives as long as the app.
// ignore: unused_element
AppLifecycleListener? _lifecycle;

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

class SmartCommunicationApp extends StatelessWidget {
  final AppDependencies dependencies;

  const SmartCommunicationApp({super.key, required this.dependencies});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: dependencies),
        Provider<ViewModelFactory>.value(value: dependencies),
        ChangeNotifierProvider.value(value: dependencies.languageViewModel),
        ChangeNotifierProvider.value(value: dependencies.authViewModel),
        ChangeNotifierProvider.value(value: dependencies.contactListViewModel),
        ChangeNotifierProvider.value(value: dependencies.reminderViewModel),
        ChangeNotifierProvider.value(value: dependencies.checkInViewModel),
        ChangeNotifierProvider.value(value: dependencies.privacyViewModel),
        ChangeNotifierProvider.value(value: dependencies.feedbackViewModel),
        ChangeNotifierProvider.value(value: dependencies.tutorialViewModel),
        ChangeNotifierProvider.value(value: dependencies.phoneWatchViewModel),
        ChangeNotifierProvider.value(
          value: dependencies.morningBriefingViewModel,
        ),
        ChangeNotifierProvider.value(value: dependencies.healthViewModel),
        ChangeNotifierProvider.value(value: dependencies.dailyHealthViewModel),
        ChangeNotifierProvider.value(
          value: dependencies.healthSuggestionViewModel,
        ),
        ChangeNotifierProvider.value(
          value: dependencies.caregiverChatViewModel,
        ),
        ChangeNotifierProvider.value(value: dependencies.screenTimeViewModel),
        Provider.value(value: dependencies.healthReportViewModel),
        ChangeNotifierProvider.value(value: dependencies.checkRequestViewModel),
        ChangeNotifierProvider.value(value: dependencies.medicalCardViewModel),
        ChangeNotifierProvider.value(
          value: dependencies.medicineStockViewModel,
        ),
        ChangeNotifierProvider.value(value: dependencies.safeZoneViewModel),
        ChangeNotifierProvider.value(value: dependencies.emergencyViewModel),
        ChangeNotifierProvider.value(value: dependencies.voiceCommandViewModel),
        ChangeNotifierProvider.value(
          value: dependencies.caregiverLinkViewModel,
        ),
        ChangeNotifierProvider.value(value: dependencies.friendViewModel),
        ChangeNotifierProvider.value(
          value: dependencies.caregiverHomeViewModel,
        ),
        ChangeNotifierProvider.value(value: dependencies.cloudSyncViewModel),
        ChangeNotifierProvider.value(value: dependencies.userProfileViewModel),
        ChangeNotifierProvider.value(value: dependencies.profilePhotoViewModel),
        ChangeNotifierProvider.value(value: dependencies.speechInputViewModel),
        ChangeNotifierProvider.value(value: dependencies.chatbotViewModel),
        ChangeNotifierProvider.value(value: dependencies.assistantViewModel),
        ChangeNotifierProvider.value(value: dependencies.wakeWordViewModel),
        ChangeNotifierProvider.value(value: dependencies.scamCheckViewModel),
        ChangeNotifierProvider.value(value: dependencies.messagingViewModel),
        ChangeNotifierProvider.value(value: dependencies.callViewModel),
        ChangeNotifierProvider.value(
          value: dependencies.voiceAssistanceViewModel,
        ),
      ],
      child: Consumer<LanguageViewModel>(
        builder: (context, language, _) => MaterialApp(
          title: 'PulseChat',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(
            highContrast: context.watch<UserProfileViewModel>().highContrast,
          ),
          locale: language.locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          navigatorKey: _navigatorKey,
          navigatorObservers: [
            _ScreenChangeObserver(dependencies.voiceAssistanceViewModel),
          ],
          home: const AppGate(),
          builder: (context, child) => _AppFrame(child: child!),
        ),
      ),
    );
  }
}

/// Places the speaking / voice-unavailable bar below every screen, and the
/// helpers that open screens from the wake word, message taps and calls.
class _AppFrame extends StatelessWidget {
  const _AppFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceAssistanceViewModel>();
    // The panel stays after speech ends ("Said just now"); while it is
    // shown it takes the bottom inset, so the page must not add it again.
    // With the keyboard open the panel would sit hidden behind it and
    // still take room above it: it is left out until the keyboard closes.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final barBelow =
        !keyboardOpen && (voice.showPanel || voice.showUnavailableNotice);

    // The profile's text size applies on top of the phone's font size.
    final media = MediaQuery.of(context);
    final textScale = context.watch<UserProfileViewModel>().textScale;
    final scaled = media.copyWith(
      textScaler: textScale == 1.0
          ? media.textScaler
          : TextScaler.linear(media.textScaler.scale(1) * textScale),
    );
    return MediaQuery(
      data: scaled,
      child: Stack(
        children: [
          Column(
            children: [
              Expanded(
                // The bars below keep clear of the system navigation area, so the
                // screens above them do not need to. Without a bar, the screens
                // are kept clear of it here (e.g. the last button of a list).
                // Built from [scaled] so the text size is kept. The same
                // widgets are used either way: changing them would move the
                // Navigator and rebuild every open screen.
                child: MediaQuery(
                  // With the keyboard open it already covers the system
                  // buttons' area: no screen keeps clear of it then (an
                  // empty strip showed between a message box and the
                  // keyboard, e.g. with Samsung's keyboard).
                  data: barBelow || media.viewInsets.bottom > 0
                      ? scaled.removePadding(removeBottom: true)
                      : scaled,
                  child: ColoredBox(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: SafeArea(
                      top: false,
                      left: false,
                      right: false,
                      bottom: !barBelow && media.viewInsets.bottom == 0,
                      child: child,
                    ),
                  ),
                ),
              ),
              const SpeakingBanner(),
            ],
          ),
          _WakeWordOpener(navigatorKey: _navigatorKey),
          _MessageTapOpener(navigatorKey: _navigatorKey),
          _CallOpener(navigatorKey: _navigatorKey),
        ],
      ),
    );
  }
}

/// Decides the first screen: language → sign-in → (cloud restore) →
/// (elderly) emergency contact → optional Safe Zone → role-based home.
class AppGate extends StatelessWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.watch<LanguageViewModel>().hasChosenLanguage) {
      return const LanguageSelectionView();
    }

    final auth = context.watch<AuthenticationViewModel>();
    final user = auth.currentUser;
    if (auth.isInitialising) return const _LoadingView();
    if (user == null) return const LoginView();
    // The email link must be tapped before the app is used.
    if (auth.needsEmailVerification) return const VerifyEmailView();
    // Agreement to the privacy notice, once per account (PDPA).
    if (context.watch<PrivacyViewModel>().needsConsent(user.userId)) {
      return const PrivacyConsentView();
    }
    // The user's cloud records arrive first, so setup is not offered again.
    if (context.watch<CloudSyncViewModel>().isRestoring) {
      return const _LoadingView();
    }
    if (user.role == UserRole.caregiver) return const CaregiverHomeView();

    final contacts = context.watch<ContactListViewModel>();
    if (contacts.isLoading) return const _LoadingView();
    if (!contacts.hasEmergencyContact) {
      return SafetySetupView(elderlyUserId: user.userId);
    }
    if (context.watch<SafeZoneViewModel>().needsSetupOffer) {
      return SafeZoneIntroView(elderlyUserId: user.userId);
    }
    // A new account: a short tour of the home screen, once.
    final tutorial = context.watch<TutorialViewModel>();
    if (tutorial.needsTutorial(user.userId)) {
      return TutorialView(onDone: () => tutorial.finish(user.userId));
    }
    return const ElderlyHomeView();
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  // Placeholder cards rather than a spinner while the account loads.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SkeletonList(cards: 4, label: context.l10n.loadingLabel),
  );
}

/// Opens the conversation whose message notification was tapped.
class _MessageTapOpener extends StatefulWidget {
  const _MessageTapOpener({required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  State<_MessageTapOpener> createState() => _MessageTapOpenerState();
}

class _MessageTapOpenerState extends State<_MessageTapOpener> {
  late final MessagingViewModel _messaging = context.read<MessagingViewModel>();

  @override
  void initState() {
    super.initState();
    _messaging.addListener(_open);
  }

  void _open() {
    final conversation = _messaging.takeOpenRequest();
    final navigator = widget.navigatorKey.currentState;
    if (conversation != null && navigator != null) {
      openConversationView(navigator, conversation);
    }
  }

  @override
  void dispose() {
    _messaging.removeListener(_open);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Shows the call screen over any screen when a call is placed or comes in.
class _CallOpener extends StatefulWidget {
  const _CallOpener({required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  State<_CallOpener> createState() => _CallOpenerState();
}

class _CallOpenerState extends State<_CallOpener> {
  late final CallViewModel _calls = context.read<CallViewModel>();

  @override
  void initState() {
    super.initState();
    _calls.addListener(_open);
  }

  void _open() {
    if (!_calls.isActive || _calls.phase == CallPhase.ended) return;
    if (CallView.isOpen) return;
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    CallView.isOpen = true;
    openCallView(navigator);
  }

  @override
  void dispose() {
    _calls.removeListener(_open);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// "Hi Po" heard: the AI Assistant opens (or, if open, starts) listening for
/// the request.
class _WakeWordOpener extends StatefulWidget {
  const _WakeWordOpener({required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  State<_WakeWordOpener> createState() => _WakeWordOpenerState();
}

class _WakeWordOpenerState extends State<_WakeWordOpener> {
  StreamSubscription<void>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = context.read<WakeWordViewModel>().wakeUps.listen((_) {
      final navigator = widget.navigatorKey.currentState;
      if (navigator == null || !mounted) return;
      final user = context.read<AuthenticationViewModel>().currentUser;
      if (user != null && !user.isElderly) {
        // A caregiver: their AI Assistant, a plain chat.
        if (CaregiverChatView.isOpen) {
          CaregiverChatView.listenRequests.value++;
        } else {
          openCaregiverChatView(navigator, listenNow: true);
        }
      } else if (ChatbotView.isOpen) {
        ChatbotView.listenRequests.value++;
      } else {
        openChatbotView(navigator, listenNow: true);
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Closes the idle "Speaking..." panel when another page opens or closes
/// (dialogs do not count), after the frame so no listener runs mid-build.
class _ScreenChangeObserver extends NavigatorObserver {
  _ScreenChangeObserver(this._voice);

  final VoiceAssistanceViewModel _voice;

  void _changed(Route<dynamic>? route) {
    if (route is! PageRoute) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _voice.screenChanged());
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _changed(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _changed(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _changed(newRoute);
}
