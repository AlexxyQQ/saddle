import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../formatters/display_line_preview.dart';

class VehicleLinePreview extends StatelessWidget {
  const VehicleLinePreview({required this.template, super.key});

  final String template;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final rendered = DisplayLinePreview.render(template: template);
    final shown = DisplayLinePreview.shown(rendered: rendered);
    final tooLong = DisplayLinePreview.overflows(rendered: rendered);
    final message = shown.isEmpty
        ? LocaleKeys.features_vehicleSettings_displayPresets_previewEmpty.tr()
        : LocaleKeys.features_vehicleSettings_displayPresets_preview.tr(
            args: [shown],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: t.callout.copyWith(
            color: shown.isEmpty ? c.inkTertiary : c.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (tooLong)
          Text(
            LocaleKeys.features_vehicleSettings_displayPresets_previewTooLong
                .tr(args: ['${DisplayLinePreview.clusterMax}']),
            style: t.footnote.copyWith(color: c.warning),
          ),
      ],
    );
  }
}
