import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/entities/care_status.dart';
import '../enums/care_item_content.dart';

abstract final class CareFormat {
  static String detail({required CareStatus status}) {
    final km = status.kmLeft;
    final days = status.daysLeft;
    if (km != null) {
      return km < 0
          ? LocaleKeys.features_care_kmOver.tr(args: ['${-km}'])
          : LocaleKeys.features_care_kmLeft.tr(args: ['$km']);
    }
    if (days != null) {
      return days < 0
          ? LocaleKeys.features_care_daysOver.tr(args: ['${-days}'])
          : LocaleKeys.features_care_daysLeft.tr(args: ['$days']);
    }
    final record = status.record;
    return record.item.byDate
        ? LocaleKeys.features_care_setDate.tr()
        : LocaleKeys.features_care_logDone.tr(
            args: ['${record.everyKm ?? record.item.defaultEveryKm}'],
          );
  }

  static double? used({required CareStatus status}) {
    final left = status.kmLeft;
    final every = status.record.everyKm ?? status.record.item.defaultEveryKm;
    if (left == null || every == null || every <= 0) {
      return null;
    }
    return (1 - left / every).clamp(0.0, 1.0);
  }

  static String summary({required CareStatus status}) =>
      '${status.record.item.title}: ${detail(status: status)}';

  static String decimal({required double value, required String locale}) =>
      NumberFormat('0.0', locale).format(value);

  static String money({required double value, required String locale}) =>
      NumberFormat('0.00', locale).format(value);
}
