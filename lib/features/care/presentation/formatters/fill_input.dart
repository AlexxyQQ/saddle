import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/params/add_fill_params.dart';

abstract final class FillInput {
  static double? number({required String text}) {
    final trimmed = text.trim().replaceAll(',', '.');
    return trimmed.isEmpty ? null : double.tryParse(trimmed);
  }

  static double? positive({required String text}) {
    final value = number(text: text);
    return value != null && value > 0 ? value : null;
  }

  static String text({required double? value}) => value == null
      ? ''
      : value == value.roundToDouble()
      ? '${value.round()}'
      : '$value';

  static String? odometerError({required String text}) =>
      positive(text: text) == null
      ? LocaleKeys.features_care_fillInvalid.tr()
      : null;

  static String? optionalError({required String text}) {
    if (text.trim().isEmpty) {
      return null;
    }
    final value = number(text: text);
    return value == null || value < 0
        ? LocaleKeys.features_care_fillNumberInvalid.tr()
        : null;
  }

  static AddFillParams? params({
    required String odometer,
    required String litres,
    required String cost,
    required bool full,
  }) {
    final km = positive(text: odometer);
    if (km == null ||
        optionalError(text: litres) != null ||
        optionalError(text: cost) != null) {
      return null;
    }
    return AddFillParams(
      odometerTenths: (km * 10).round(),
      litres: positive(text: litres),
      cost: positive(text: cost),
      full: full,
    );
  }
}
