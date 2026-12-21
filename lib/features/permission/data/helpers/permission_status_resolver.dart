import 'package:permission_handler/permission_handler.dart';

import '../../domain/enums/app_permission_status.dart';

abstract final class PermissionStatusResolver {
  static AppPermissionStatus fromPlatform(PermissionStatus status) =>
      switch (status) {
        PermissionStatus.granted => AppPermissionStatus.granted,
        PermissionStatus.limited => AppPermissionStatus.limited,
        PermissionStatus.provisional => AppPermissionStatus.provisional,
        PermissionStatus.restricted => AppPermissionStatus.restricted,
        PermissionStatus.permanentlyDenied =>
          AppPermissionStatus.permanentlyDenied,
        PermissionStatus.denied => AppPermissionStatus.denied,
      };

  static AppPermissionStatus resolve({
    required List<List<Permission>> alternatives,
    required Map<Permission, PermissionStatus> statuses,
  }) {
    final perAlternative = [
      for (final group in alternatives)
        _weakest([
          for (final permission in group)
            fromPlatform(statuses[permission] ?? PermissionStatus.denied),
        ]),
    ];
    final usable = perAlternative.where((status) => status.isGranted);
    if (usable.isNotEmpty) {
      return usable.reduce(
        (a, b) => a.restrictionRank <= b.restrictionRank ? a : b,
      );
    }
    return _weakest(perAlternative);
  }

  static AppPermissionStatus _weakest(List<AppPermissionStatus> statuses) =>
      statuses.reduce((a, b) => a.restrictionRank >= b.restrictionRank ? a : b);
}
