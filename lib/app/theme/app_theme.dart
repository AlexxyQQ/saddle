import 'package:flutter/material.dart';

import '../../core/presentation/design/theme/saddle_theme_data.dart';

abstract final class AppTheme {
  static ThemeData get light => buildTheme(brightness: Brightness.light);
  static ThemeData get dark => buildTheme(brightness: Brightness.dark);

  static ThemeData buildTheme({required Brightness brightness}) =>
      SaddleThemeData.build(brightness: brightness);
}
