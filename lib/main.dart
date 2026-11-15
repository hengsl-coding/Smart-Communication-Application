import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_dependencies.dart';
import 'app_theme.dart';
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
import 'UI_layer/view/Contact Management View/safety_setup_view.dart';
import 'UI_layer/view/Home View/elderly_home_view.dart';
import 'UI_layer/view/Chatbot View/chatbot_view.dart';
import 'UI_layer/view/Voice Command View/voice_command_view.dart';
import 'UI_layer/view/Shared Widgets/live_island.dart';
import 'UI_layer/view/Messaging View/conversation_view.dart';
import 'UI_layer/viewmodel/Messaging ViewModel/messaging_viewmodel.dart';
import 'UI_layer/view/Home View/caregiver_home_view.dart';
import 'UI_layer/view/Safe Zone View/safe_zone_intro_view.dart';
import 'UI_layer/view/Voice Assistance View/speaking_banner.dart';
import 'UI_layer/view/Voice Command View/voice_command_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await AppDependencies.initialise();
  // Coming back to the app counts as using it (well-being summary).
  _lifecycle = AppLifecycleListener(
    onResume: dependencies.wellbeingSharingViewModel.markActive,
  );
  runApp(SmartCommunicationApp(dependencies: dependencies));
}

/// Lives as long as the app.
// ignore: unused_element
AppLifecycleListener? _lifecycle;

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

/// The route on top of the navigator, so the app frame knows whether the
/// elderly home (which has its own "Tap to speak" pill) is showing. It
/// follows the actual top route instead of counting pushes and pops, which
/// could drift and leave two "Tap to speak" buttons on the home screen.
final _TopRoute _topRoute = _TopRoute();

class _TopRoute extends NavigatorObserver {
  /// Whether the navigator's first route is on top (nothing pushed over it).
  final ValueNotifier<bool> firstOnTop = ValueNotifier(true);
  Route<dynamic>? _top;

  // Routes change while the navigator builds, so listeners are told after
  // the frame, when Route.isFirst is settled too.
  void _set(Route<dynamic>? top) {
    _top = top;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => firstOnTop.value = _top?.isFirst ?? true,
    );
  }

  // Dialogs and bottom sheets (popup routes) are not screens: the screen
  // below them stays on top, so the voice bar does not appear over them.
  static bool _isScreen(Route<dynamic>? route) => route is! PopupRoute;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isScreen(route)) _set(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route == _top) _set(_screenAtOrBelow(previousRoute));
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route == _top) _set(_screenAtOrBelow(previousRoute));
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute == _top && _isScreen(newRoute)) _set(newRoute);
  }

  /// [route] if it is a screen; a popup is never the top screen, so the
  /// first route is assumed below it (popups close before their screen).
  Route<dynamic>? _screenAtOrBelow(Route<dynamic>? route) =>
      _isScreen(route) ? route : null;
}

class SmartCommunicationApp extends StatelessWidget {
  final AppDependencies dependencies;

  const SmartCommunicationApp({super.key, required this.dependencies});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: dependencies),
        ChangeNotifierProvider.value(value: dependencies.languageViewModel),
        ChangeNotifierProvider.value(value: dependencies.authViewModel),
        ChangeNotifierProvider.value(value: dependencies.contactListViewModel),
        ChangeNotifierProvider.value(value: dependencies.reminderViewModel),
        ChangeNotifierProvider.value(value: dependencies.safeZoneViewModel),
        ChangeNotifierProvider.value(value: dependencies.emergencyViewModel),
        ChangeNotifierProvider.value(value: dependencies.voiceCommandViewModel),
        ChangeNotifierProvider.value(
          value: dependencies.caregiverLinkViewModel,
        ),
        ChangeNotifierProvider.value(
          value: dependencies.caregiverHomeViewModel,
        ),
        ChangeNotifierProvider.value(value: dependencies.cloudSyncViewModel),
        ChangeNotifierProvider.value(value: dependencies.userProfileViewModel),
        ChangeNotifierProvider.value(value: dependencies.profilePhotoViewModel),
        ChangeNotifierProvider.value(value: dependencies.speechInputViewModel),
        ChangeNotifierProvider.value(value: dependencies.chatbotViewModel),
        ChangeNotifierProvider.value(value: dependencies.scamCheckViewModel),
        ChangeNotifierProvider.value(value: dependencies.messagingViewModel),
        ChangeNotifierProvider.value(
          value: dependencies.voiceAssistanceViewModel,
        ),
      ],
      child: Consumer<LanguageViewModel>(
        builder: (context, language, _) => MaterialApp(
          title: 'Smart Communication',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(
            highContrast: context.watch<UserProfileViewModel>().highContrast,
          ),
          locale: language.locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          navigatorKey: _navigatorKey,
          navigatorObservers: [_topRoute],
          home: const AppGate(),
          builder: (context, child) => _AppFrame(child: child!),
        ),
      ),
    );
  }
}

/// Places the voice command button and the speaking / voice-unavailable
/// bar below every screen.
class _AppFrame extends StatelessWidget {
  const _AppFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      ElderlyHomeView.isShown,
      VoiceCommandView.isOnTop,
      ConversationView.isOnTop,
      ChatbotView.isOnTop,
      _topRoute.firstOnTop,
    ]),
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final user = context.watch<AuthenticationViewModel>().currentUser;
    final voice = context.watch<VoiceAssistanceViewModel>();
    // Hidden while typing so the keyboard and the bar do not compete.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    // On the elderly home itself, its own pill replaces the bar.
    final homeOnTop =
        ElderlyHomeView.isShown.value && _topRoute.firstOnTop.value;
    final showVoiceBar =
        user != null &&
        user.isElderly &&
        !keyboardOpen &&
        !homeOnTop &&
        !VoiceCommandView.isOnTop.value &&
        !ConversationView.isOnTop.value &&
        !ChatbotView.isOnTop.value;
    final barBelow =
        showVoiceBar || voice.isSpeaking || voice.showUnavailableNotice;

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
      // The live island floats over every screen, at the top centre.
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
                  data: barBelow
                      ? scaled.removePadding(removeBottom: true)
                      : scaled,
                  child: ColoredBox(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: SafeArea(
                      top: false,
                      left: false,
                      right: false,
                      bottom: !barBelow,
                      child: child,
                    ),
                  ),
                ),
              ),
              if (showVoiceBar) VoiceCommandBar(navigatorKey: _navigatorKey),
              const SpeakingBanner(),
            ],
          ),
          LiveIsland(navigatorKey: _navigatorKey),
          _MessageTapOpener(navigatorKey: _navigatorKey),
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
    return const ElderlyHomeView();
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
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
