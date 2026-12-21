import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/enums/display_token.dart';

enum DisplayLinePreset {
  range(DisplayToken.range, '{range} KM'),
  time(DisplayToken.time, '{time}'),
  odo(DisplayToken.odo, '{odo} KM'),
  trip(DisplayToken.trip, '{trip} KM'),
  fuel(DisplayToken.fuel, '{fuel}'),
  mileage(DisplayToken.mileage, '{mileage} KMPL'),
  temp(DisplayToken.temp, '{temp}');

  const DisplayLinePreset(this.token, this.template);

  final DisplayToken token;
  final String template;

  String get label => switch (this) {
    DisplayLinePreset.range =>
      LocaleKeys.features_vehicleSettings_displayPresets_tokens_range.tr(),
    DisplayLinePreset.time =>
      LocaleKeys.features_vehicleSettings_displayPresets_tokens_time.tr(),
    DisplayLinePreset.odo =>
      LocaleKeys.features_vehicleSettings_displayPresets_tokens_odo.tr(),
    DisplayLinePreset.trip =>
      LocaleKeys.features_vehicleSettings_displayPresets_tokens_trip.tr(),
    DisplayLinePreset.fuel =>
      LocaleKeys.features_vehicleSettings_displayPresets_tokens_fuel.tr(),
    DisplayLinePreset.mileage =>
      LocaleKeys.features_vehicleSettings_displayPresets_tokens_mileage.tr(),
    DisplayLinePreset.temp =>
      LocaleKeys.features_vehicleSettings_displayPresets_tokens_temp.tr(),
  };

  TextEditingValue insertInto({required TextEditingValue value}) {
    final text = value.text;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final before = text.substring(0, start);
    final after = text.substring(end);
    final leading = before.isNotEmpty && !before.endsWith(' ') ? ' ' : '';
    final trailing = after.isNotEmpty && !after.startsWith(' ') ? ' ' : '';
    return TextEditingValue(
      text: '$before$leading$template$trailing$after',
      selection: TextSelection.collapsed(
        offset: before.length + leading.length + template.length,
      ),
    );
  }
}
