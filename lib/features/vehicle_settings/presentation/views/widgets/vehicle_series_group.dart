import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../../../../../core/services/vehicle/domain/enums/vehicle_series.dart';
import '../../enums/vehicle_model_content.dart';
import '../../enums/vehicle_series_content.dart';
import 'vehicle_model_option.dart';

class VehicleSeriesGroup extends StatefulWidget {
  const VehicleSeriesGroup({
    required this.series,
    required this.picked,
    super.key,
  });

  final VehicleSeries series;
  final VehicleModel? picked;

  @override
  State<VehicleSeriesGroup> createState() => _VehicleSeriesGroupState();
}

class _VehicleSeriesGroupState extends State<VehicleSeriesGroup> {
  late bool _expanded = widget.picked?.series == widget.series;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final reduced = SaddleMotion.reduced(context);
    final series = widget.series;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SaddleListTile(
          title: series.title,
          icon: Icons.two_wheeler_rounded,
          tone: widget.picked?.series == series
              ? SaddleTone.accent
              : SaddleTone.neutral,
          trailing: AnimatedRotation(
            turns: _expanded ? 0.25 : 0,
            duration: reduced ? Duration.zero : SaddleMotion.quick,
            child: Icon(Icons.chevron_right_rounded, color: c.inkTertiary),
          ),
          onTap: () {
            unawaited(Haptics.play(SaddleHaptic.selection));
            setState(() => _expanded = !_expanded);
          },
        ),
        ClipRect(
          child: AnimatedSize(
            duration: reduced ? Duration.zero : SaddleMotion.quick,
            curve: SaddleMotion.emphasizedCurve,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final model in series.models)
                        VehicleModelOption(
                          id: 'vehicle_settings_model_${model.name}',
                          title: model.title,
                          selected: widget.picked == model,
                          model: model,
                        ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ),
      ],
    );
  }
}
