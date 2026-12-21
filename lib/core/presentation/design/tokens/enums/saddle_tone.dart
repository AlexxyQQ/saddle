import 'package:flutter/widgets.dart';

import '../saddle_colors.dart';

enum SaddleTone { neutral, accent, success, warning, danger }

extension SaddleToneColors on SaddleTone {
  Color foreground(SaddleColors c) => switch (this) {
    SaddleTone.neutral => c.inkSecondary,
    SaddleTone.accent => c.accent,
    SaddleTone.success => c.success,
    SaddleTone.warning => c.warning,
    SaddleTone.danger => c.danger,
  };

  Color soft(SaddleColors c) => switch (this) {
    SaddleTone.neutral => c.surfaceSunken,
    SaddleTone.accent => c.accentSoft,
    SaddleTone.success => c.successSoft,
    SaddleTone.warning => c.warningSoft,
    SaddleTone.danger => c.dangerSoft,
  };
}
