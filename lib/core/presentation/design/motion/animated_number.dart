import 'package:flutter/widgets.dart';

import 'saddle_springs.dart';
import 'spring_builder.dart';

class AnimatedNumber extends StatelessWidget {
  const AnimatedNumber({
    required this.value,
    required this.format,
    super.key,
    this.style,
    this.spring = SaddleSpring.smooth,
    this.textAlign,
    this.maxLines = 1,
    this.initialValue,
  });

  final double value;
  final String Function(double value) format;
  final TextStyle? style;
  final SaddleSpring spring;
  final TextAlign? textAlign;
  final int maxLines;

  final double? initialValue;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final tabular = base.copyWith(
      fontFeatures: <FontFeature>[
        ...?base.fontFeatures,
        const FontFeature.tabularFigures(),
      ],
    );
    return Semantics(
      label: format(value),
      excludeSemantics: true,
      child: SpringBuilder(
        value: value,
        spring: spring,
        initialValue: initialValue,
        builder: (context, current, _) => Text(
          format(current),
          style: tabular,
          textAlign: textAlign,
          maxLines: maxLines,
          softWrap: false,
          overflow: TextOverflow.visible,
        ),
      ),
    );
  }
}
