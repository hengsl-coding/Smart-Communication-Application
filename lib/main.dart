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

import 'UI_layer/view/Language Selection View/language_selection_view.dart';
import 'UI_layer/view/Authentication Login View/login_view.dart';
import 'UI_layer/view/Contact Management View/safety_setup_view.dart';
import 'UI_layer/view/Home View/elderly_home_view.dart';
import 'UI_layer/view/Home View/caregiver_home_view.dart';
import 'UI_layer/view/Safe Zone View/safe_zone_intro_view.dart';
import 'UI_layer/view/Voice Assistance View/speaking_banner.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = await AppDependencies.initialise();
  runApp(SmartCommunicationApp(dependencies: dependencies));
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
        ChangeNotifierProvider.value(
          value: dependencies.voiceAssistanceViewModel,
        ),
      ],
      child: Consumer<LanguageViewModel>(
        builder: (context, language, _) => MaterialApp(
          title: 'Smart Communication',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          locale: language.locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AppGate(),
          // Speaking / voice-unavailable bar below every screen.
          builder: (context, child) => Column(
            children: [
              Expanded(child: child!),
              const SpeakingBanner(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Decides the first screen: language → sign-in → (elderly) emergency
/// contact → optional Safe Zone → role-based home.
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
