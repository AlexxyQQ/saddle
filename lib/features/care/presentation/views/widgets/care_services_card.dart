import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/care_bloc.dart';
import 'care_item_tile.dart';

class CareServicesCard extends StatelessWidget {
  const CareServicesCard({required this.state, super.key});

  final CareState state;

  @override
  Widget build(BuildContext context) => SaddleSection(
    title: LocaleKeys.features_care_servicesTitle.tr(),
    child: SaddleCard(
      padding: const EdgeInsets.symmetric(vertical: SaddleSpacing.sm),
      child: Column(
        children: [
          SaddleListTile(icon: Icons.speed, title: state.odometerText),
          for (final status in state.statuses)
            CareItemTile(status: status, state: state),
        ],
      ),
    ),
  );
}
