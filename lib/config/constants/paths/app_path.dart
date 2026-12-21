abstract final class AppPaths {
  static const String splashRoute = '/';
  static const String dashboard = '/dashboard';

  static const String permission = '/permission';

  static const String permissionParam = 'permission';

  static const String permissionPattern = '$permission/:$permissionParam';

  static String permissionPath(String permissionName) =>
      '$permission/$permissionName';
}
