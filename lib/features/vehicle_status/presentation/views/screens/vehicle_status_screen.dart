import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../../domain/enums/status_view.dart';
import '../../bloc/vehicle_status_bloc.dart';
import '../../enums/status_view_content.dart';
import '../../enums/vehicle_status_load.dart';
import '../widgets/widgets_exports.dart';

class VehicleStatusScreen extends StatelessWidget {
  const VehicleStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final c = SaddleColors.of(context);
    final canPop = Navigator.of(context).canPop();
    return BlocListener<VehicleStatusBloc, VehicleStatusState>(
      listenWhen: (previous, current) =>
          current.load.isReady &&
          current.failure != null &&
          previous.failure != current.failure,
      listener: (context, state) {
        unawaited(Haptics.play(SaddleHaptic.error));
        SaddleToast.show(
          context,
          message: state.errorText!,
          tone: SaddleTone.danger,
          icon: Icons.error_outline_rounded,
        );
      },
      child: Scaffold(
        backgroundColor: c.canvas,
        appBar: AppBar(
          title: Semantics(
            identifier: 'vehicle_status_title',
            header: true,
            child: Text(
              LocaleKeys.features_vehicleStatus_title.tr(),
              key: const Key('vehicle_status_title'),
            ),
          ),
          leading: canPop
              ? Semantics(
                  identifier: 'vehicle_status_back',
                  child: BackButton(
                    key: const Key('vehicle_status_back'),
                    onPressed: () => context.router.maybePop(),
                  ),
                )
              : null,
          actions: [
            BlocSelector<VehicleStatusBloc, VehicleStatusState, bool>(
              selector: (state) => state.canResetSession,
              builder: (context, canReset) => canReset
                  ? Semantics(
                      identifier: 'vehicle_status_reset_session',
                      child: SaddleIconButton(
                        key: const Key('vehicle_status_reset_session'),
                        variant: SaddleIconButtonVariant.plain,
                        icon: Icons.restart_alt_rounded,
                        semanticLabel: LocaleKeys
                            .features_vehicleStatus_resetSession
                            .tr(),
                        onPressed: () => context.read<VehicleStatusBloc>().add(
                          const VehicleStatusSessionReset(),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        body: AppContent(
          child:
              BlocSelector<
                VehicleStatusBloc,
                VehicleStatusState,
                ({VehicleStatusLoad load, StatusView? view, String? errorText})
              >(
                selector: (state) => (
                  load: state.load,
                  view: state.view,
                  errorText: state.errorText,
                ),
                builder: (context, selected) => switch (selected.load) {
                  VehicleStatusLoad.loading => const StatusLoadingView(),
                  VehicleStatusLoad.failure => SaddleStateView.error(
                    title:
                        selected.errorText ??
                        LocaleKeys.common_errors_somethingWentWrong.tr(),
                    primaryLabel: LocaleKeys.features_vehicleStatus_retry.tr(),
                    primaryId: 'vehicle_status_retry',
                    onPrimary: () => context.read<VehicleStatusBloc>().add(
                      const VehicleStatusStarted(),
                    ),
                  ),
                  VehicleStatusLoad.ready => switch (selected.view) {
                    final view? when view.showsSections =>
                      SingleChildScrollView(
                        padding: const EdgeInsets.all(
                          SaddleSpacing.screenGutter,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            StatusViewBanner(view: view),
                            const LiveSection(),
                            const HealthSection(),
                            const TyresSection(),
                            const TripsSection(),
                            const TrackSection(),
                          ],
                        ),
                      ),
                    final view? => SaddleStateView(
                      key: Key('vehicle_status_state_${view.name}'),
                      icon: view.icon,
                      title: view.title,
                      message: view.message,
                      tone: view.tone,
                    ),
                    null => const StatusLoadingView(),
                  },
                },
              ),
        ),
      ),
    );
  }
}
