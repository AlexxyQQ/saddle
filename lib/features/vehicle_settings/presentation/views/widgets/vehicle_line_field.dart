import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../enums/display_line_preset.dart';
import 'vehicle_line_preview.dart';

class VehicleLineField extends StatefulWidget {
  const VehicleLineField({
    required this.id,
    required this.label,
    required this.value,
    required this.maxLength,
    required this.suggestRange,
    required this.onChanged,
    super.key,
    this.helper,
  });

  final String id;
  final String label;
  final String value;
  final int maxLength;
  final bool suggestRange;
  final ValueChanged<String> onChanged;
  final String? helper;

  @override
  State<VehicleLineField> createState() => _VehicleLineFieldState();
}

class _VehicleLineFieldState extends State<VehicleLineField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _insert(DisplayLinePreset preset) {
    final next = preset.insertInto(value: _controller.value);
    if (next.text.length > widget.maxLength) {
      return;
    }
    unawaited(Haptics.play(SaddleHaptic.selection));
    _controller.value = next;
    widget.onChanged(next.text);
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.xs,
      children: [
        Semantics(
          identifier: widget.id,
          child: TextFormField(
            key: Key(widget.id),
            controller: _controller,
            maxLength: widget.maxLength,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: widget.label,
              helperText: widget.helper,
              helperMaxLines: 3,
            ),
            onChanged: widget.onChanged,
          ),
        ),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final empty = _controller.text.trim().isEmpty;
            final suggested = widget.suggestRange && empty;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: SaddleSpacing.xs,
              children: [
                VehicleLinePreview(template: _controller.text),
                Text(
                  LocaleKeys.features_vehicleSettings_displayPresets_insert
                      .tr(),
                  style: t.footnote.copyWith(color: c.inkSecondary),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: SaddleSpacing.sm,
                    children: [
                      for (final preset in DisplayLinePreset.values)
                        Semantics(
                          identifier: '${widget.id}_preset_${preset.name}',
                          child: SaddleChip(
                            key: Key('${widget.id}_preset_${preset.name}'),
                            icon: suggested && preset == DisplayLinePreset.range
                                ? Icons.auto_awesome_rounded
                                : null,
                            label: preset.label,
                            selected: false,
                            onSelected:
                                preset
                                        .insertInto(value: _controller.value)
                                        .text
                                        .length >
                                    widget.maxLength
                                ? null
                                : (_) => _insert(preset),
                          ),
                        ),
                    ],
                  ),
                ),
                if (suggested)
                  Text(
                    key: Key('${widget.id}_suggestion'),
                    LocaleKeys
                        .features_vehicleSettings_displayPresets_suggestRange
                        .tr(),
                    style: t.footnote.copyWith(color: c.accent),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
