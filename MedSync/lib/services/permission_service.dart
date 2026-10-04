import 'package:permission_handler/permission_handler.dart';

/// Defines which permission groups are required for each role.
enum AppPermissionType { location, phone }

class PermissionService {
  /// Checks if ALL required permissions for the given types are granted.
  static Future<bool> areAllGranted(List<AppPermissionType> types) async {
    for (final type in types) {
      final permissions = _permissionsFor(type);
      for (final p in permissions) {
        final status = await p.status;
        if (!status.isGranted) return false;
      }
    }
    return true;
  }

  /// Requests all permissions for the given types.
  /// Returns true only if ALL are granted.
  static Future<bool> requestAll(List<AppPermissionType> types) async {
    final List<Permission> all = [];
    for (final type in types) {
      all.addAll(_permissionsFor(type));
    }
    final Map<Permission, PermissionStatus> statuses = await all.request();
    return statuses.values.every((s) => s.isGranted);
  }

  /// Returns the [Permission] list that maps to a given [AppPermissionType].
  static List<Permission> _permissionsFor(AppPermissionType type) {
    switch (type) {
      case AppPermissionType.location:
        return [Permission.locationWhenInUse];
      case AppPermissionType.phone:
        return [Permission.phone];
    }
  }

  /// Opens the app settings page so the user can manually grant permissions.
  static Future<void> openSettings() => openAppSettings();
}
