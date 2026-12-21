import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../../bloc/vehicle_settings_bloc.dart';

class VehicleModelOption extends StatelessWidget {
  const VehicleModelOption({
    required this.id,
    required this.title,
    required this.selected,
    required this.model,
    super.key,
  });

  final String id;
  final String title;
  final bool selected;
  final VehicleModel? model;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    return Semantics(
      identifier: id,
      selected: selected,
      child: SaddleListTile(
        key: Key(id),
        title: title,
        tone: selected ? SaddleTone.accent : SaddleTone.neutral,
        icon: selected ? Icons.radio_button_checked : Icons.radio_button_off,
        trailing: selected
            ? Icon(
                Icons.check_rounded,
                color: c.accent,
                semanticLabel: LocaleKeys.features_vehicleSettings_selected
                    .tr(),
              )
            : null,
        onTap: () {
          unawaited(Haptics.play(SaddleHaptic.selection));
          context.read<VehicleSettingsBloc>().add(
            VehicleSettingsModelPicked(model),
          );
        },
      ),
    );
  }
}
