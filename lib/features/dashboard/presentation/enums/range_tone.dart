import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/presentation/design/design.dart';

enum RangeTone {
  normal,
  low,
  danger;

  static const int lowKm = 25;
  static const int dangerKm = 10;
  static const int rearmMarginKm = 5;

  static RangeTone of({required int km}) {
    if (km <= dangerKm) {
      return RangeTone.danger;
    }
    return km <= lowKm ? RangeTone.low : RangeTone.normal;
  }

  bool get isAlert => this != RangeTone.normal;

  SaddleTone get tone => switch (this) {
    RangeTone.normal => SaddleTone.accent,
    RangeTone.low => SaddleTone.warning,
    RangeTone.danger => SaddleTone.danger,
  };

  String? get label => switch (this) {
    RangeTone.normal => null,
    RangeTone.low => LocaleKeys.features_dashboard_range_low.tr(),
    RangeTone.danger => LocaleKeys.features_dashboard_range_critical.tr(),
  };
}
