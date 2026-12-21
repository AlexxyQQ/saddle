import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class VehicleToggleRow extends StatelessWidget {
  const VehicleToggleRow({
    required this.id,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
    super.key,
  });

  final String id;
  final String title;
  final String? subtitle;
  final bool value;
  final IconData? icon;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    return Semantics(
      identifier: id,
      child: SaddleListTile(
        key: Key(id),
        icon: icon,
        tone: change == null ? SaddleTone.neutral : SaddleTone.accent,
        title: title,
        subtitle: subtitle,
        onTap: change == null
            ? null
            : () {
                unawaited(Haptics.play(SaddleHaptic.selection));
                change(!value);
              },
        trailing: ExcludeSemantics(
          child: IgnorePointer(
            child: SaddleSwitch(value: value, onChanged: change),
          ),
        ),
      ),
    );
  }
}
