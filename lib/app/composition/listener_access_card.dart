import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/constants/gen/locale_keys.g.dart';
import '../../core/presentation/design/design.dart';
import '../../features/dashboard/presentation/views/widgets/widgets_exports.dart';
import '../../features/permission/domain/enums/app_permission.dart';
import '../../features/permission/presentation/bloc/permission_bloc.dart';
import '../../features/permission/presentation/enums/permission_content.dart';

class ListenerAccessCard extends StatefulWidget {
  const ListenerAccessCard({super.key});

  static const AppPermission permission = AppPermission.notificationListener;

  @override
  State<ListenerAccessCard> createState() => _ListenerAccessCardState();
}

class _ListenerAccessCardState extends State<ListenerAccessCard>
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
    if (state == AppLifecycleState.resumed) {
      context.read<PermissionBloc>().add(
        const PermissionChecked(ListenerAccessCard.permission),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    const permission = ListenerAccessCard.permission;
    return BlocBuilder<PermissionBloc, PermissionState>(
      builder: (context, state) {
        if (!state.needsAction(permission)) {
          return const SizedBox.shrink();
        }
        final requesting = state.isRequesting(permission);
        return Semantics(
          identifier: 'dashboard_listener',
          container: true,
          child: DashboardCard(
            key: const Key('dashboard_listener'),
            label: LocaleKeys.features_dashboard_listener_title.tr(),
            value: '',
            icon: permission.icon,
            detail: LocaleKeys.features_dashboard_listener_message.tr(),
            action: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(
                identifier: 'dashboard_listener_open',
                container: true,
                child: SaddleButton(
                  key: const Key('dashboard_listener_open'),
                  label: LocaleKeys.features_dashboard_listener_open.tr(),
                  variant: SaddleButtonVariant.tonal,
                  size: SaddleButtonSize.compact,
                  onPressed: requesting
                      ? null
                      : () => context.read<PermissionBloc>().add(
                          const PermissionRequested(permission),
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
