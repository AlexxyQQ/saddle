import 'package:auto_route/auto_route.dart';

import '../../../../app/router/app_router.gr.dart';
import '../../domain/enums/app_permission.dart';
import 'permission_gate.dart';

class PermissionGuard extends AutoRouteGuard {
  PermissionGuard({
    required this.permission,
    required PermissionGate gate,
    this.allowIfSkipped = true,
  }) : _gate = gate;

  final AppPermission permission;
  final bool allowIfSkipped;
  final PermissionGate _gate;

  @override
  Future<void> onNavigation(
    NavigationResolver resolver,
    StackRouter router,
  ) async {
    if (await _canProceed()) {
      resolver.next();
      return;
    }
    final done = await router.push<bool>(
      PermissionRoute(permission: permission.name),
    );
    if (done == true && await _canProceed()) {
      resolver.next();
    } else {
      resolver.next(false);
    }
  }

  Future<bool> _canProceed() =>
      _gate.canProceed(permission: permission, allowIfSkipped: allowIfSkipped);
}
