import 'package:equatable/equatable.dart';

import '../../../../permission/domain/enums/app_permission.dart';

sealed class OnboardingPermissionsEvent extends Equatable {
  const OnboardingPermissionsEvent();

  @override
  List<Object?> get props => const [];
}

final class OnboardingPermissionsStarted extends OnboardingPermissionsEvent {
  const OnboardingPermissionsStarted();
}

final class OnboardingPermissionsRefreshed extends OnboardingPermissionsEvent {
  const OnboardingPermissionsRefreshed();
}

final class OnboardingPermissionsAllRequested
    extends OnboardingPermissionsEvent {
  const OnboardingPermissionsAllRequested();
}

final class OnboardingPermissionRequested extends OnboardingPermissionsEvent {
  const OnboardingPermissionRequested({required this.permission});

  final AppPermission permission;

  @override
  List<Object?> get props => [permission];
}
