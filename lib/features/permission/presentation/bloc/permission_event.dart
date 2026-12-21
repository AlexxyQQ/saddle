part of 'permission_bloc.dart';

sealed class PermissionEvent extends Equatable {
  const PermissionEvent();

  @override
  List<Object?> get props => [];
}

final class PermissionChecked extends PermissionEvent {
  const PermissionChecked(this.permission);

  final AppPermission permission;

  @override
  List<Object?> get props => [permission];
}

final class PermissionRequested extends PermissionEvent {
  const PermissionRequested(this.permission);

  final AppPermission permission;

  @override
  List<Object?> get props => [permission];
}

final class PermissionSkipped extends PermissionEvent {
  const PermissionSkipped(this.permission);

  final AppPermission permission;

  @override
  List<Object?> get props => [permission];
}

final class PermissionSettingsOpened extends PermissionEvent {
  const PermissionSettingsOpened();
}
