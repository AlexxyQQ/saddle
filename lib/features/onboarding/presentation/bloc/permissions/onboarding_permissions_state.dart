import 'package:easy_localization/easy_localization.dart';
import 'package:equatable/equatable.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/error/failure.dart';
import '../../../../../core/presentation/failure_text.dart';
import '../../../../permission/domain/enums/app_permission.dart';
import '../../enums/cluster_permission_content.dart';
import '../../enums/permissions_cta_action.dart';
import 'cluster_permission_item.dart';

final class OnboardingPermissionsState extends Equatable {
  const OnboardingPermissionsState({
    this.items = const [],
    this.isLoading = false,
    this.isRequesting = false,
    this.hasRequestedAll = false,
    this.lastChanged,
    this.failure,
  });

  static const List<AppPermission> clusterOrder = [
    AppPermission.bluetooth,
    AppPermission.location,
    AppPermission.background,
    AppPermission.sms,
    AppPermission.notification,
    AppPermission.phone,
    AppPermission.callLog,
  ];

  final List<ClusterPermissionItem> items;
  final bool isLoading;
  final bool isRequesting;
  final bool hasRequestedAll;
  final AppPermission? lastChanged;
  final Failure? failure;

  int get remaining => items.where((item) => item.isPending).length;

  int get availableCount => items.where((item) => item.isAvailable).length;

  bool get canContinue => remaining == 0 || hasRequestedAll;

  bool get showInitialLoader => items.isEmpty && failure == null;

  bool get showBlockingError => items.isEmpty && failure != null;

  bool get isBusy => showInitialLoader || isRequesting;

  ClusterPermissionItem itemFor({required AppPermission permission}) {
    for (final item in items) {
      if (item.permission == permission) {
        return item;
      }
    }
    return ClusterPermissionItem.unknown(permission: permission);
  }

  String get statusMessage {
    final failure = this.failure;
    if (failure != null) {
      return failure.displayText;
    }
    if (showInitialLoader) {
      return LocaleKeys.features_onboarding_permissions_loading.tr();
    }
    if (isRequesting) {
      return LocaleKeys.features_onboarding_permissions_status_requesting.tr();
    }
    if (remaining == 0) {
      return LocaleKeys.features_onboarding_permissions_status_allActive.tr(
        namedArgs: {'count': '$availableCount'},
      );
    }
    if (hasRequestedAll) {
      return LocaleKeys.features_onboarding_permissions_status_partial.tr(
        namedArgs: {'count': '$remaining'},
      );
    }
    final changed = lastChanged;
    if (changed == null) {
      return LocaleKeys.features_onboarding_permissions_status_initial.tr(
        namedArgs: {'count': '$remaining'},
      );
    }
    final item = itemFor(permission: changed);
    final namedArgs = {'name': changed.clusterName, 'count': '$remaining'};
    if (item.status.isGranted) {
      return LocaleKeys.features_onboarding_permissions_status_enabled.tr(
        namedArgs: namedArgs,
      );
    }
    if (item.status.requiresSettings) {
      return LocaleKeys.features_onboarding_permissions_status_needsSettings.tr(
        namedArgs: namedArgs,
      );
    }
    return LocaleKeys.features_onboarding_permissions_status_denied.tr(
      namedArgs: namedArgs,
    );
  }

  PermissionsCtaAction get ctaAction {
    if (showBlockingError) {
      return PermissionsCtaAction.retry;
    }
    if (isBusy) {
      return PermissionsCtaAction.waiting;
    }
    return canContinue
        ? PermissionsCtaAction.proceed
        : PermissionsCtaAction.requestAll;
  }

  String get ctaIdentifier => showBlockingError
      ? 'onboarding_permissions_retry'
      : 'onboarding_permissions_cta';

  String get ctaLabel {
    if (showBlockingError) {
      return LocaleKeys.common_words_retry.tr();
    }
    if (isRequesting) {
      return LocaleKeys.features_onboarding_permissions_cta_requesting.tr();
    }
    if (showInitialLoader || remaining == 0) {
      return LocaleKeys.features_onboarding_permissions_cta_continueToPairing
          .tr();
    }
    if (hasRequestedAll) {
      return LocaleKeys.features_onboarding_permissions_cta_continueAnyway.tr();
    }
    return LocaleKeys.features_onboarding_permissions_cta_allowRemaining.tr(
      namedArgs: {'count': '$remaining'},
    );
  }

  @override
  List<Object?> get props => [
    items,
    isLoading,
    isRequesting,
    hasRequestedAll,
    lastChanged,
    failure,
  ];
}
