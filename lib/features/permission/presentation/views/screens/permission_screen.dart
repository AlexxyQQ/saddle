import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../../app/router/app_router.gr.dart';
import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../config/constants/paths/app_path.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../../domain/enums/app_permission.dart';
import '../../bloc/permission_bloc.dart';
import '../../enums/permission_content.dart';
import '../widgets/widgets_exports.dart';

@RoutePage()
class PermissionScreen extends StatefulWidget implements AutoRouteWrapper {
  const PermissionScreen({
    @PathParam(AppPaths.permissionParam) required this.permission,
    super.key,
  });

  final String permission;

  @override
  Widget wrappedRoute(BuildContext context) {
    return BlocProvider<PermissionBloc>(
      create: (_) => context.read<GetIt>()<PermissionBloc>(),
      child: this,
    );
  }

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  AppPermission? _permission;
  AppLifecycleListener? _lifecycle;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    final permission = AppPermission.tryParse(widget.permission);
    _permission = permission;
    if (permission == null) {
      return;
    }
    final bloc = context.read<PermissionBloc>()
      ..add(PermissionChecked(permission));
    _lifecycle = AppLifecycleListener(
      onResume: () => bloc.add(PermissionChecked(permission)),
    );
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  void _finish() {
    if (_finished) {
      return;
    }
    _finished = true;
    final router = context.router;
    if (router.canPop()) {
      unawaited(router.maybePop(true));
    } else {
      unawaited(router.replaceAll([const SplashRoute()]));
    }
  }

  void _showReAskDialog(AppPermission permission) {
    final bloc = context.read<PermissionBloc>();
    unawaited(
      ModalService.showPopup<void>(
        context: context,
        builder: (dialogContext) => AppPopupDialog(
          title: permission.reAskTitleKey.tr(),
          content: Text(permission.reAskMessageKey.tr()),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(LocaleKeys.common_words_cancel.tr()),
            ),
            TextButton(
              key: const Key('permission_open_settings_button'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                bloc.add(const PermissionSettingsOpened());
              },
              child: Text(LocaleKeys.common_words_confirm.tr()),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final permission = _permission;
    if (permission == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(LocaleKeys.common_errors_somethingWentWrong.tr()),
        ),
      );
    }

    return MultiBlocListener(
      listeners: [
        BlocListener<PermissionBloc, PermissionState>(
          listenWhen: (previous, current) =>
              !previous.canProceed(permission) &&
              current.canProceed(permission),
          listener: (context, state) => _finish(),
        ),
        BlocListener<PermissionBloc, PermissionState>(
          listenWhen: (previous, current) =>
              previous.isRequesting(permission) &&
              !current.isRequesting(permission),
          listener: (context, state) {
            if (state.shouldPromptForSettings(permission: permission)) {
              _showReAskDialog(permission);
            }
          },
        ),
        BlocListener<PermissionBloc, PermissionState>(
          listenWhen: (previous, current) =>
              current.hasError && previous.error != current.error,
          listener: (context, state) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.errorMessage!)));
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(),
        body: BlocBuilder<PermissionBloc, PermissionState>(
          builder: (context, state) => PermissionPromptView(
            permission: permission,
            isLoading: state.isRequesting(permission),
            onContinue: () => context.read<PermissionBloc>().add(
              PermissionRequested(permission),
            ),
            onSkip: () => context.read<PermissionBloc>().add(
              PermissionSkipped(permission),
            ),
          ),
        ),
      ),
    );
  }
}
