import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class DashboardNumeral extends StatelessWidget {
  const DashboardNumeral({
    required this.value,
    required this.style,
    this.number,
    this.format,
    super.key,
  });

  final String value;
  final double? number;
  final String Function(double value)? format;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final live = number;
    final formatter = format;
    if (live != null && formatter != null) {
      return AnimatedNumber(value: live, format: formatter, style: style);
    }
    return Text(value, style: style, maxLines: 1, softWrap: false);
  }
}
