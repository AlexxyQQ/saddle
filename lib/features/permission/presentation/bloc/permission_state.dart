part of 'permission_bloc.dart';

final class PermissionState extends Equatable {
  const PermissionState({
    this.statuses = const {},
    this.skipped = const {},
    this.requesting,
    this.error,
  });

  final Map<AppPermission, AppPermissionStatus> statuses;

  final Set<AppPermission> skipped;

  final AppPermission? requesting;

  final Failure? error;

  AppPermissionStatus? statusOf(AppPermission permission) =>
      statuses[permission];

  bool isRequesting(AppPermission permission) => requesting == permission;

  bool isGranted(AppPermission permission) =>
      statuses[permission]?.isGranted ?? false;

  bool isSkipped(AppPermission permission) => skipped.contains(permission);

  bool canProceed(AppPermission permission) =>
      isGranted(permission) || isSkipped(permission);

  bool shouldPromptForSettings({required AppPermission permission}) =>
      !canProceed(permission) &&
      (statusOf(permission)?.requiresSettings ?? false);

  bool needsAction(AppPermission permission) => switch (statuses[permission]) {
    null || AppPermissionStatus.restricted => false,
    final status => !status.isGranted,
  };

  bool get hasError => error != null;
  String? get errorMessage => error?.displayText;

  PermissionState copyWith({
    Map<AppPermission, AppPermissionStatus>? statuses,
    Set<AppPermission>? skipped,
    AppPermission? Function()? requesting,
    Failure? Function()? error,
  }) {
    return PermissionState(
      statuses: statuses ?? this.statuses,
      skipped: skipped ?? this.skipped,
      requesting: requesting != null ? requesting() : this.requesting,
      error: error != null ? error() : this.error,
    );
  }

  @override
  List<Object?> get props => [statuses, skipped, requesting, error];
}
