import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/services/dialler_service.dart';
import 'core/storage/local_store.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/user_account.dart';
import 'features/auth/view/login_view.dart';
import 'features/auth/viewmodel/auth_view_model.dart';
import 'features/contacts/data/contact_repository.dart';
import 'features/contacts/view/safety_setup_view.dart';
import 'features/contacts/viewmodel/contact_list_view_model.dart';
import 'features/home/view/caregiver_home_view.dart';
import 'features/home/view/elderly_home_view.dart';
import 'features/settings/view/language_selection_view.dart';
import 'features/settings/viewmodel/language_view_model.dart';
import 'l10n/app_localizations.dart';

/// Root widget. Repositories (Model layer) are injected here so they can be
/// swapped from local storage to Firebase without changing any ViewModel.
class SmartCommunicationApp extends StatelessWidget {
  const SmartCommunicationApp({
    super.key,
    required this.store,
    required this.authRepository,
    required this.contactRepository,
    this.dialler = const DiallerService(),
  });

  final LocalStore store;
  final AuthRepository authRepository;
  final ContactRepository contactRepository;
  final DiallerService dialler;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ContactRepository>.value(value: contactRepository),
        ChangeNotifierProvider(create: (_) => LanguageViewModel(store)),
        ChangeNotifierProvider(
          create: (_) => AuthViewModel(authRepository)..restoreSession(),
        ),
        // Session-scoped: follows the signed-in elderly user.
        ChangeNotifierProxyProvider<AuthViewModel, ContactListViewModel>(
          create: (_) => ContactListViewModel(contactRepository, dialler),
          update: (_, auth, viewModel) {
            final user = auth.user;
            return viewModel!
              ..attachUser(user?.role == UserRole.elderly ? user!.userId : null);
          },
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
        ),
      ),
    );
  }
}

/// Decides the first screen: language → sign-in → (elderly) safety setup →
/// role-based home.
class AppGate extends StatelessWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context) {
    if (!context.watch<LanguageViewModel>().hasChosenLanguage) {
      return const LanguageSelectionView();
    }

    final auth = context.watch<AuthViewModel>();
    final user = auth.user;
    if (auth.isInitialising) return const _LoadingView();
    if (user == null) return const LoginView();
    if (user.role == UserRole.caregiver) return const CaregiverHomeView();

    final contacts = context.watch<ContactListViewModel>();
    if (contacts.isLoading) return const _LoadingView();
    if (!contacts.hasEmergencyContact) {
      return SafetySetupView(elderlyUserId: user.userId);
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
