import 'package:uuid/uuid.dart';

import 'local_database.dart';

const String _installationIdKey = 'registered_device_id';

/// One random id per app installation, kept on the device: it names this
/// phone for push messages and for the "new phone" sign-in code.
Future<String> installationId(
  LocalDatabaseService localDatabaseService, [
  Uuid uuid = const Uuid(),
]) async {
  final existing = localDatabaseService.getValue(_installationIdKey);
  if (existing != null) return existing;
  final id = uuid.v4();
  await localDatabaseService.setValue(_installationIdKey, id);
  return id;
}
