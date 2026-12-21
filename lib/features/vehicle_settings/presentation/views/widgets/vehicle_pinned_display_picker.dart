import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/services/vehicle/domain/enums/display_pin.dart';
import '../../enums/display_pin_content.dart';

class VehiclePinnedDisplayPicker extends StatelessWidget {
  const VehiclePinnedDisplayPicker({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final DisplayPin selected;
  final ValueChanged<DisplayPin>? onSelected;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final select = onSelected;
    return Column(
      key: const Key('vehicle_settings_pinned'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.xs,
      children: [
        Semantics(
          header: true,
          child: Text(
            LocaleKeys.features_vehicleSettings_pinned_title.tr(),
            style: t.body,
          ),
        ),
        Text(
          LocaleKeys.features_vehicleSettings_pinned_hint.tr(),
          style: t.footnote.copyWith(color: c.inkSecondary),
        ),
        Wrap(
          spacing: SaddleSpacing.sm,
          children: [
            for (final pin in DisplayPin.values)
              Semantics(
                identifier: 'vehicle_settings_pinned_${pin.name}',
                child: SaddleChip(
                  key: Key('vehicle_settings_pinned_${pin.name}'),
                  label: pin.label,
                  selected: pin == selected,
                  onSelected: select == null ? null : (_) => select(pin),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
