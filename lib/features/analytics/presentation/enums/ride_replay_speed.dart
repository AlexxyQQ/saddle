import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';

enum RideReplaySpeed {
  x1(1),
  x2(2),
  x5(5),
  x10(10),
  x30(30),
  x60(60);

  const RideReplaySpeed(this.factor);

  static const RideReplaySpeed initial = RideReplaySpeed.x10;

  final int factor;

  String get label =>
      LocaleKeys.features_analytics_replaySpeedOption.tr(args: ['$factor']);
}
