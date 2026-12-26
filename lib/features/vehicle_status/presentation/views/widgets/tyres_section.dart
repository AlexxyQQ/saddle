import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../domain/entities/tyre_status.dart';
import '../../bloc/vehicle_status_bloc.dart';
import 'status_note.dart';
import 'status_section_card.dart';
import 'tyre_wheel_readings.dart';

class TyresSection extends StatelessWidget {
  const TyresSection({super.key});

  static const String _id = 'tyres';
  static const String _frontId = 'front';
  static const String _rearId = 'rear';

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocSelector<VehicleStatusBloc, VehicleStatusState, TyreStatus?>(
      selector: (state) => state.tyres,
      builder: (context, tyres) {
        if (tyres == null) {
          return const SizedBox.shrink();
        }
        final front = tyres.front;
        final rear = tyres.rear;
        return StatusSectionCard(
          identifier: _id,
          title: LocaleKeys.features_vehicleStatus_tyres_title.tr(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (front != null)
                TyreWheelReadings(
                  idKey: _frontId,
                  title: LocaleKeys.features_vehicleStatus_tyres_front.tr(),
                  reading: front,
                ),
              if (rear != null)
                TyreWheelReadings(
                  idKey: _rearId,
                  title: LocaleKeys.features_vehicleStatus_tyres_rear.tr(),
                  reading: rear,
                ),
              StatusNote(
                text: LocaleKeys.features_vehicleStatus_tyres_unitNote.tr(),
              ),
            ],
          ),
        );
      },
    );
  }
}
