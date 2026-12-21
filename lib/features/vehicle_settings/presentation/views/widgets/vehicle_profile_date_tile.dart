import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../enums/vehicle_profile_date_field.dart';
import '../../formatters/vehicle_profile_format.dart';
import '../../forms/vehicle_profile_form_controller.dart';

class VehicleProfileDateTile extends StatelessWidget {
  const VehicleProfileDateTile({
    required this.form,
    required this.field,
    super.key,
  });

  static const int _earliestYear = 1990;
  static const int _futureYears = 30;

  final VehicleProfileFormController form;
  final VehicleProfileDateField field;

  Future<void> _pick(BuildContext context) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final first = DateTime(_earliestYear);
    final last = field.pastOnly ? today : DateTime(today.year + _futureYears);
    final current = form.dateOf(field: field) ?? today;
    final initial = current.isAfter(last)
        ? last
        : current.isBefore(first)
        ? first
        : current;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: field.label,
    );
    if (picked != null) {
      unawaited(Haptics.play(SaddleHaptic.selection));
      form.setDate(field: field, value: picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return ListenableBuilder(
      listenable: form,
      builder: (context, _) {
        final value = form.dateOf(field: field);
        return Semantics(
          identifier: field.id,
          button: true,
          child: InkWell(
            key: Key(field.id),
            borderRadius: SaddleRadii.mdAll,
            onTap: () => unawaited(_pick(context)),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: field.label,
                suffixIcon: value == null
                    ? Icon(Icons.event_rounded, color: c.inkTertiary)
                    : IconButton(
                        key: Key('${field.id}_clear'),
                        icon: const Icon(Icons.close_rounded),
                        tooltip: LocaleKeys
                            .features_vehicleSettings_profile_clearDate
                            .tr(args: [field.label]),
                        onPressed: () => form.setDate(field: field),
                      ),
              ),
              child: Text(
                value == null
                    ? LocaleKeys.features_vehicleSettings_profile_notSet.tr()
                    : VehicleProfileFormat.date(value: value),
                style: t.body.copyWith(
                  color: value == null ? c.inkTertiary : c.ink,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
