import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/vehicle_search_cubit.dart';

class VehicleSearchCard extends StatelessWidget {
  const VehicleSearchCard({this.extras = const [], super.key});

  static const String switchId = 'vehicle_search_switch';

  final List<Widget> extras;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final android = Theme.of(context).platform == TargetPlatform.android;
    return BlocBuilder<VehicleSearchCubit, VehicleSearchState>(
      builder: (context, state) {
        final cubit = context.read<VehicleSearchCubit>();
        final change = state.saving
            ? null
            : (bool value) => unawaited(cubit.toggle(enabled: value));
        return Padding(
          padding: const EdgeInsets.only(bottom: SaddleSpacing.sectionGap),
          child: SaddleSection(
            title: LocaleKeys.features_vehicleSearch_section.tr(),
            child: SaddleCard(
              padding: const EdgeInsets.symmetric(vertical: SaddleSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    identifier: switchId,
                    toggled: state.enabled,
                    child: SaddleListTile(
                      key: const Key(switchId),
                      icon: Icons.bluetooth_searching_rounded,
                      tone: change == null
                          ? SaddleTone.neutral
                          : SaddleTone.accent,
                      title: LocaleKeys.features_vehicleSearch_title.tr(),
                      subtitle: android
                          ? LocaleKeys.features_vehicleSearch_hintAndroid.tr()
                          : LocaleKeys.features_vehicleSearch_hintIos.tr(),
                      onTap: change == null
                          ? null
                          : () {
                              unawaited(Haptics.play(SaddleHaptic.selection));
                              change(!state.enabled);
                            },
                      trailing: ExcludeSemantics(
                        child: IgnorePointer(
                          child: SaddleSwitch(
                            value: state.enabled,
                            onChanged: change,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Semantics(
                    liveRegion: true,
                    child: Padding(
                      key: const Key('vehicle_search_status'),
                      padding: const EdgeInsets.fromLTRB(
                        SaddleSpacing.lg,
                        SaddleSpacing.xs,
                        SaddleSpacing.lg,
                        SaddleSpacing.sm,
                      ),
                      child: Text(
                        state.statusText,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                  if (state.enabled) ...extras,
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
