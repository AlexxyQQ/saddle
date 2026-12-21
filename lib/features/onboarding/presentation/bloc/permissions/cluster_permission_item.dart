import 'package:easy_localization/easy_localization.dart';
import 'package:equatable/equatable.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../permission/domain/enums/app_permission.dart';
import '../../../../permission/domain/enums/app_permission_status.dart';
import '../../enums/cluster_hotspot_tone.dart';
import '../../enums/cluster_permission_content.dart';

final class ClusterPermissionItem extends Equatable {
  const ClusterPermissionItem({
    required this.permission,
    required this.status,
    required this.isAvailable,
  });

  const ClusterPermissionItem.unknown({required this.permission})
    : status = AppPermissionStatus.restricted,
      isAvailable = false;

  final AppPermission permission;
  final AppPermissionStatus status;
  final bool isAvailable;

  bool get isPending => isAvailable && !status.isGranted;

  ClusterHotspotTone get tone {
    if (!isAvailable) {
      return ClusterHotspotTone.unavailable;
    }
    return status.isGranted
        ? ClusterHotspotTone.granted
        : ClusterHotspotTone.pending;
  }

  String get dockLabel {
    final namedArgs = {'name': permission.clusterName};
    return switch (tone) {
      ClusterHotspotTone.unavailable =>
        LocaleKeys.features_onboarding_permissions_dock_unavailable.tr(
          namedArgs: namedArgs,
        ),
      ClusterHotspotTone.granted =>
        LocaleKeys.features_onboarding_permissions_dock_enabled.tr(
          namedArgs: namedArgs,
        ),
      ClusterHotspotTone.pending when status.requiresSettings =>
        LocaleKeys.features_onboarding_permissions_dock_needsSettings.tr(
          namedArgs: namedArgs,
        ),
      ClusterHotspotTone.pending =>
        LocaleKeys.features_onboarding_permissions_dock_disabled.tr(
          namedArgs: namedArgs,
        ),
    };
  }

  @override
  List<Object?> get props => [permission, status, isAvailable];
}
