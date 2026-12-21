import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/garage_bloc.dart';
import '../../bloc/vehicle_settings_bloc.dart';
import '../widgets/widgets_exports.dart';

class VehicleSettingsScreen extends StatelessWidget {
  const VehicleSettingsScreen({super.key, this.backup});

  final Widget? backup;

  static const double _maxWidth = 720;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final canPop = Navigator.of(context).canPop();
    return SaddleLargeTitleScaffold(
      title: LocaleKeys.features_vehicleSettings_title.tr(),
      leading: canPop
          ? SaddleIconButton(
              variant: SaddleIconButtonVariant.plain,
              icon: Icons.arrow_back_ios_new_rounded,
              semanticLabel: MaterialLocalizations.of(
                context,
              ).backButtonTooltip,
              onPressed: () => context.router.maybePop(),
            )
          : null,
      slivers: [
        SliverToBoxAdapter(
          child: Semantics(
            identifier: 'vehicle_settings_title',
            container: true,
            header: true,
            label: LocaleKeys.features_vehicleSettings_title.tr(),
            child: const SizedBox(
              key: Key('vehicle_settings_title'),
              height: 1,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: BlocListener<GarageBloc, GarageState>(
            listenWhen: (previous, current) =>
                (previous.loaded &&
                    previous.selectedAddress != current.selectedAddress) ||
                (current.failure != null &&
                    previous.failure != current.failure),
            listener: (context, state) {
              final error = state.errorText;
              if (error != null) {
                unawaited(Haptics.play(SaddleHaptic.error));
                SaddleToast.show(
                  context,
                  message: error,
                  tone: SaddleTone.danger,
                  icon: Icons.error_outline_rounded,
                );
                return;
              }
              context.read<VehicleSettingsBloc>().add(
                const VehicleSettingsStarted(),
              );
            },
            child: BlocConsumer<VehicleSettingsBloc, VehicleSettingsState>(
              listenWhen: (previous, current) => !previous.sent && current.sent,
              listener: (context, state) {
                unawaited(Haptics.play(SaddleHaptic.success));
                SaddleToast.show(
                  context,
                  message: LocaleKeys.features_vehicleSettings_sent.tr(),
                  tone: SaddleTone.success,
                  icon: Icons.check_circle_outline_rounded,
                );
              },
              builder: (context, state) => Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: VehicleSettingsBody(state: state),
                ),
              ),
            ),
          ),
        ),
        if (backup case final card?)
          SliverToBoxAdapter(
            child: Align(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxWidth),
                child: Padding(
                  padding: const EdgeInsets.all(SaddleSpacing.lg),
                  child: card,
                ),
              ),
            ),
          ),
        const SliverToBoxAdapter(
          child: SizedBox(height: SaddleSpacing.sectionGap),
        ),
      ],
    );
  }
}
