import '../../../External_services/Permissions/permissions.dart';

export '../../../External_services/Permissions/permissions.dart'
    show AppPermission;

/// Device permission status and requests (Heng Siang Lun, FR1.2, Figure
/// 4.5.6).
class PermissionService {
  final PermissionsExternal permissionsExternal;

  PermissionService(this.permissionsExternal);

  Future<bool> isGranted(AppPermission permission) =>
      permissionsExternal.isGranted(permission);

  Future<bool> request(AppPermission permission) =>
      permissionsExternal.request(permission);

  Future<bool> openSettings() => permissionsExternal.openSettings();
}
