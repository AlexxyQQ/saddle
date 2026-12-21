import 'package:flutter/material.dart';

import '../../core/presentation/design/design.dart';

class OnboardingDarkTheme extends StatelessWidget {
  const OnboardingDarkTheme({required this.child, super.key});

  final Widget child;

  static final ThemeData _data = SaddleThemeData.build(
    brightness: Brightness.dark,
  );

  @override
  Widget build(BuildContext context) => Theme(data: _data, child: child);
}
