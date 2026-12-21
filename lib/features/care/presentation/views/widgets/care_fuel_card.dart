import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/care_bloc.dart';
import 'add_fill_dialog.dart';
import 'care_fill_tile.dart';

class CareFuelCard extends StatelessWidget {
  const CareFuelCard({required this.state, super.key});

  final CareState state;

  Future<void> _addFill(BuildContext context) async {
    final bloc = context.read<CareBloc>();
    final params = await AddFillDialog.show(
      context: context,
      odometerKm: state.suggestedOdometerKm,
    );
    if (params != null) {
      bloc.add(CareFillAdded(params));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (state.ev) {
      return Padding(
        padding: const EdgeInsets.only(bottom: SaddleSpacing.sectionGap),
        child: SaddleCard(
          padding: EdgeInsets.zero,
          child: SaddleListTile(
            icon: Icons.electric_scooter,
            title: LocaleKeys.features_care_evNoFuel.tr(),
          ),
        ),
      );
    }
    return SaddleSection(
      title: LocaleKeys.features_care_fuelTitle.tr(),
      child: SaddleCard(
        padding: const EdgeInsets.symmetric(vertical: SaddleSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.fills.isEmpty)
              SaddleListTile(
                key: const Key('care_fills_empty'),
                icon: Icons.local_gas_station_outlined,
                tone: SaddleTone.neutral,
                title: LocaleKeys.features_care_noFills.tr(),
              )
            else
              for (final fill in state.fills)
                CareFillTile(fill: fill, state: state),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SaddleSpacing.md,
                SaddleSpacing.sm,
                SaddleSpacing.md,
                SaddleSpacing.xs,
              ),
              child: Semantics(
                identifier: 'care_add_fill',
                child: SaddleButton(
                  key: const Key('care_add_fill'),
                  variant: SaddleButtonVariant.tonal,
                  icon: Icons.add,
                  label: LocaleKeys.features_care_addFill.tr(),
                  expand: true,
                  onPressed: () => unawaited(_addFill(context)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
