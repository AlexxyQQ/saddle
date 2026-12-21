import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/router/app_router.gr.dart';
import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/garage_bloc.dart';
import 'vehicle_garage_tile.dart';

class VehicleGarageCard extends StatelessWidget {
  const VehicleGarageCard({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<GarageBloc, GarageState>(
    builder: (context, state) => SaddleSection(
      title: LocaleKeys.features_vehicleSettings_garage_title.tr(),
      child: SaddleCard(
        key: const Key('vehicle_garage'),
        padding: const EdgeInsets.symmetric(vertical: SaddleSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (state.showsEmpty)
              SaddleListTile(
                key: const Key('garage_empty'),
                icon: Icons.two_wheeler_rounded,
                tone: SaddleTone.neutral,
                title: LocaleKeys.features_vehicleSettings_garage_empty.tr(),
              ),
            for (final bike in state.bikes)
              VehicleGarageTile(state: state, bike: bike),
            Semantics(
              identifier: 'garage_add',
              child: SaddleListTile(
                key: const Key('garage_add'),
                icon: Icons.add_rounded,
                title: LocaleKeys.features_vehicleSettings_garage_add.tr(),
                showChevron: true,
                onTap: () => unawaited(
                  context.router.root.push(
                    const OnboardingRoute(children: [OnboardingPairingRoute()]),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
