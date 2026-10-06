import 'package:shared_preferences/shared_preferences.dart';

import 'External_services/Local Storage/ls.dart';
import 'External_services/Phone Dialler/pd.dart';

import 'Data_layer/service/Local Database Service/local_database.dart';
import 'Data_layer/service/Local Auth Service/local_auth.dart';
import 'Data_layer/service/Dialler Service/dialler.dart';

import 'Data_layer/repository/User Repository/user.dart';
import 'Data_layer/repository/Settings Repository/settings.dart';
import 'Data_layer/repository/Contact Repository/contact.dart';
import 'Data_layer/repository/Contact Repository/trusted_contact.dart';

import 'UI_layer/viewmodel/Authentication Login ViewModel/auth_viewmodel.dart';
import 'UI_layer/viewmodel/Language ViewModel/language_viewmodel.dart';
import 'UI_layer/viewmodel/Contact Management ViewModel/contact_list_viewmodel.dart';
import 'UI_layer/viewmodel/Contact Management ViewModel/contact_form_viewmodel.dart';

/// Wires the external services, data-layer services, repositories and the
/// app-wide ViewModels:
///
///   View → ViewModel → Repository → Service → External service
///
/// Moving to Firebase later means adding `External_services/Firebase…`
/// gateways plus Firestore / Firebase Auth services and handing those to the
/// repositories here; ViewModels and Views stay unchanged.
class AppDependencies {
  AppDependencies(SharedPreferences preferences) {
    final localStorageExternal = LocalStorageExternal(preferences);
    const phoneDiallerExternal = PhoneDiallerExternal();

    final localDatabaseService = LocalDatabaseService(localStorageExternal);
    final localAuthService = LocalAuthService(localDatabaseService);
    const diallerService = DiallerService(phoneDiallerExternal);

    final userRepository = UserRepository(localAuthService);
    final settingsRepository = SettingsRepository(localDatabaseService);
    _contactRepository = ContactRepository(localDatabaseService);

    languageViewModel = LanguageViewModel(settingsRepository);
    authViewModel = AuthenticationViewModel(userRepository);
    contactListViewModel = ContactListViewModel(
      _contactRepository,
      diallerService,
    );

    // The contact list follows the signed-in elderly user.
    authViewModel.addListener(_syncSignedInUser);
  }

  /// Creates the dependencies and restores any saved session.
  static Future<AppDependencies> initialise() async {
    final dependencies = AppDependencies(await SharedPreferences.getInstance());
    await dependencies.authViewModel.restoreSession();
    return dependencies;
  }

  late final LanguageViewModel languageViewModel;
  late final AuthenticationViewModel authViewModel;
  late final ContactListViewModel contactListViewModel;

  late final ContactRepository _contactRepository;

  ContactFormViewModel createContactFormViewModel({
    required String elderlyUserId,
    TrustedContact? existing,
    bool isInitialSetup = false,
  }) {
    return ContactFormViewModel(
      contactRepository: _contactRepository,
      elderlyUserId: elderlyUserId,
      existing: existing,
      isInitialSetup: isInitialSetup,
    );
  }

  void _syncSignedInUser() {
    final user = authViewModel.currentUser;
    contactListViewModel.attachUser(
      user != null && user.isElderly ? user.userId : null,
    );
  }
}
