import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../enums/vehicle_profile_date_field.dart';
import '../../enums/vehicle_profile_form_field.dart';
import '../../formatters/vehicle_profile_format.dart';
import '../../forms/vehicle_profile_form_controller.dart';
import 'vehicle_profile_date_tile.dart';
import 'vehicle_profile_section.dart';
import 'vehicle_profile_text_field.dart';

class VehicleProfileFields extends StatelessWidget {
  const VehicleProfileFields({required this.form, super.key});

  final VehicleProfileFormController form;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return ListenableBuilder(
      listenable: form,
      builder: (context, _) {
        final learned = form.learnedKmpl;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (form.canUseTypical)
              Padding(
                padding: const EdgeInsets.only(bottom: SaddleSpacing.lg),
                child: Semantics(
                  identifier: 'vehicle_profile_use_typical',
                  child: SaddleButton(
                    key: const Key('vehicle_profile_use_typical'),
                    variant: SaddleButtonVariant.tonal,
                    icon: Icons.auto_fix_high_rounded,
                    label: LocaleKeys
                        .features_vehicleSettings_profile_useTypical
                        .tr(),
                    onPressed: () {
                      unawaited(Haptics.play(SaddleHaptic.selection));
                      form.useTypical();
                    },
                  ),
                ),
              ),
            VehicleProfileSection(
              title: LocaleKeys
                  .features_vehicleSettings_profile_sections_identity
                  .tr(),
              children: [
                VehicleProfileTextField(
                  form: form,
                  field: VehicleProfileFormField.registration,
                ),
                VehicleProfileDateTile(
                  form: form,
                  field: VehicleProfileDateField.purchaseDate,
                ),
                VehicleProfileTextField(
                  form: form,
                  field: VehicleProfileFormField.purchaseOdometer,
                ),
              ],
            ),
            VehicleProfileSection(
              title: form.electric
                  ? LocaleKeys
                        .features_vehicleSettings_profile_sections_fuelElectric
                        .tr()
                  : LocaleKeys.features_vehicleSettings_profile_sections_fuel
                        .tr(),
              children: [
                for (final field in form.fuelFields)
                  VehicleProfileTextField(form: form, field: field),
                if (learned != null && !form.electric)
                  Row(
                    key: const Key('vehicle_profile_learned'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: SaddleSpacing.md,
                    children: [
                      Icon(Icons.auto_graph_rounded, color: c.accent),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              LocaleKeys
                                  .features_vehicleSettings_profile_learned
                                  .tr(
                                    args: [
                                      VehicleProfileFormat.oneDecimal(
                                        value: learned,
                                      ),
                                    ],
                                  ),
                              style: t.bodyStrong.copyWith(color: c.ink),
                            ),
                            Text(
                              LocaleKeys
                                  .features_vehicleSettings_profile_learnedHint
                                  .tr(),
                              style: t.footnote.copyWith(color: c.inkSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            VehicleProfileSection(
              title: LocaleKeys
                  .features_vehicleSettings_profile_sections_service
                  .tr(),
              children: [
                VehicleProfileTextField(
                  form: form,
                  field: VehicleProfileFormField.serviceKm,
                ),
                VehicleProfileTextField(
                  form: form,
                  field: VehicleProfileFormField.serviceMonths,
                ),
                VehicleProfileDateTile(
                  form: form,
                  field: VehicleProfileDateField.lastServiceDate,
                ),
                VehicleProfileTextField(
                  form: form,
                  field: VehicleProfileFormField.lastServiceOdometer,
                ),
              ],
            ),
            VehicleProfileSection(
              title: LocaleKeys
                  .features_vehicleSettings_profile_sections_documents
                  .tr(),
              children: [
                VehicleProfileDateTile(
                  form: form,
                  field: VehicleProfileDateField.insuranceExpiry,
                ),
                if (form.showsPuc)
                  VehicleProfileDateTile(
                    form: form,
                    field: VehicleProfileDateField.pucExpiry,
                  ),
              ],
            ),
            VehicleProfileSection(
              title: LocaleKeys.features_vehicleSettings_profile_sections_notes
                  .tr(),
              children: [
                VehicleProfileTextField(
                  form: form,
                  field: VehicleProfileFormField.notes,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
