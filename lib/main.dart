import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/storage/local_store.dart';
import 'features/auth/data/local_auth_repository.dart';
import 'features/contacts/data/local_contact_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = LocalStore(await SharedPreferences.getInstance());

  runApp(SmartCommunicationApp(
    store: store,
    authRepository: LocalAuthRepository(store),
    contactRepository: LocalContactRepository(store),
  ));
}
