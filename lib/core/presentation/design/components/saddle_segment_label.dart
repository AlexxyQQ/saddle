import 'package:flutter/material.dart';

class SaddleSegmentLabel extends StatelessWidget {
  const SaddleSegmentLabel({
    required this.label,
    required this.selected,
    required this.style,
    required this.onTap,
    required this.identifier,
    super.key,
  });

  final String label;
  final bool selected;
  final TextStyle style;
  final VoidCallback onTap;
  final String? identifier;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    inMutuallyExclusiveGroup: true,
    identifier: identifier,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: Center(
      child: Text(
        label,
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      ),
    ),
  );
}
