import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/constants/gen/locale_keys.g.dart';
import '../../core/presentation/design/design.dart';
import '../../features/permission/domain/enums/app_permission.dart';
import '../../features/permission/presentation/bloc/permission_bloc.dart';
import '../../features/permission/presentation/enums/permission_content.dart';

class CrashAlertAccess extends StatefulWidget {
  const CrashAlertAccess({super.key});

  static const List<AppPermission> permissions = [
    AppPermission.location,
    AppPermission.sms,
    AppPermission.notification,
  ];

  @override
  State<CrashAlertAccess> createState() => _CrashAlertAccessState();
}

class _CrashAlertAccessState extends State<CrashAlertAccess>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      return;
    }
    final bloc = context.read<PermissionBloc>();
    for (final permission in CrashAlertAccess.permissions) {
      bloc.add(PermissionChecked(permission));
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final android = Theme.of(context).platform != TargetPlatform.iOS;
    return BlocBuilder<PermissionBloc, PermissionState>(
      builder: (context, state) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final permission in CrashAlertAccess.permissions)
            if (permission.isAvailable(isAndroid: android) &&
                state.needsAction(permission))
              Semantics(
                identifier: 'crash_alert_${permission.name}',
                button: true,
                child: SaddleListTile(
                  key: Key('crash_alert_${permission.name}'),
                  icon: permission.icon,
                  tone: SaddleTone.warning,
                  title: switch (permission) {
                    AppPermission.sms =>
                      LocaleKeys.features_crashAlert_access_sms.tr(),
                    AppPermission.location =>
                      LocaleKeys.features_crashAlert_access_location.tr(),
                    _ =>
                      LocaleKeys.features_crashAlert_access_notification.tr(),
                  },
                  subtitle: switch (permission) {
                    AppPermission.sms =>
                      LocaleKeys.features_crashAlert_access_smsHint.tr(),
                    AppPermission.location =>
                      LocaleKeys.features_crashAlert_access_locationHint.tr(),
                    _ =>
                      LocaleKeys.features_crashAlert_access_notificationHint
                          .tr(),
                  },
                  value: LocaleKeys.features_crashAlert_access_allow.tr(),
                  showChevron: true,
                  onTap: state.isRequesting(permission)
                      ? null
                      : () => context.read<PermissionBloc>().add(
                          PermissionRequested(permission),
                        ),
                ),
              ),
        ],
      ),
    );
  }
}
