import 'package:flutter/widgets.dart';

import 'rolling_digit_slot.dart';
import 'saddle_springs.dart';

class RollingDigits extends StatefulWidget {
  const RollingDigits({
    required this.value,
    required this.format,
    super.key,
    this.style,
    this.spring = SaddleSpring.smooth,
  });

  final double value;
  final String Function(double value) format;
  final TextStyle? style;
  final SaddleSpring spring;

  @override
  State<RollingDigits> createState() => _RollingDigitsState();
}

class _RollingDigitsState extends State<RollingDigits> {
  bool _increasing = true;

  @override
  void didUpdateWidget(RollingDigits oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _increasing = widget.value >= oldWidget.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.style ?? DefaultTextStyle.of(context).style;
    final style = base.copyWith(
      fontFeatures: <FontFeature>[
        ...?base.fontFeatures,
        const FontFeature.tabularFigures(),
      ],
    );
    final text = widget.format(widget.value);
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(text: '0', style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final cell = painter.size;
    painter.dispose();
    final chars = text.split('');
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        children: [
          for (var i = 0; i < chars.length; i++)
            if (_isDigit(chars[i]))
              RollingDigitSlot(
                key: ValueKey<int>(chars.length - i),
                digit: int.parse(chars[i]),
                increasing: _increasing,
                style: style,
                cell: cell,
                spring: widget.spring,
              )
            else
              Text(chars[i], style: style, softWrap: false),
        ],
      ),
    );
  }

  static bool _isDigit(String c) =>
      c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
}
