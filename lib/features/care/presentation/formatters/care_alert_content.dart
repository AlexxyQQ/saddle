import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/entities/care_alert.dart';
import 'care_format.dart';

extension CareAlertContent on CareAlert {
  static const int refuelId = 4101;
  static const int lowFuelId = 4102;
  static const int dueId = 4103;

  int get notificationId => switch (this) {
    CareRefuelAlert() => refuelId,
    CareLowFuelAlert() => lowFuelId,
    CareDueAlert() => dueId,
  };

  String get title => switch (this) {
    CareRefuelAlert() =>
      LocaleKeys.features_care_notifications_refuelTitle.tr(),
    CareLowFuelAlert() =>
      LocaleKeys.features_care_notifications_lowFuelTitle.tr(),
    CareDueAlert() => LocaleKeys.features_care_notifications_dueTitle.tr(),
  };

  String get body => switch (this) {
    CareRefuelAlert(:final odometerKm) =>
      LocaleKeys.features_care_notifications_refuelBody.tr(
        args: [odometerKm.toStringAsFixed(1)],
      ),
    CareLowFuelAlert(:final rangeKm?) =>
      LocaleKeys.features_care_notifications_lowFuelRange.tr(
        args: ['$rangeKm'],
      ),
    CareLowFuelAlert(:final bars) =>
      LocaleKeys.features_care_notifications_lowFuelBars.tr(
        args: ['${bars ?? 0}'],
      ),
    CareDueAlert(:final items) =>
      items.map((status) => CareFormat.summary(status: status)).join('\n'),
  };
}
