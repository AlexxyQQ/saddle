import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';

abstract final class VehicleStatusFormat {
  static const int _centisPerSecond = 100;
  static const int _secondsPerMinute = 60;

  static String decimal({required double value, int digits = 1}) =>
      value.toStringAsFixed(digits);

  static String lap({required int timeCs}) {
    final minutes = timeCs ~/ (_centisPerSecond * _secondsPerMinute);
    final seconds = timeCs ~/ _centisPerSecond % _secondsPerMinute;
    final centis = timeCs % _centisPerSecond;
    return LocaleKeys.features_vehicleStatus_track_lapTime.tr(
      args: [
        '$minutes',
        seconds.toString().padLeft(2, '0'),
        centis.toString().padLeft(2, '0'),
      ],
    );
  }

  static String duration({required Duration value}) {
    final hours = value.inHours;
    final minutes = value.inMinutes % _secondsPerMinute;
    final seconds = value.inSeconds % _secondsPerMinute;
    if (hours > 0) {
      return LocaleKeys.features_vehicleStatus_duration_hoursMinutes.tr(
        args: ['$hours', '$minutes'],
      );
    }
    return minutes > 0
        ? LocaleKeys.features_vehicleStatus_duration_minutesSeconds.tr(
            args: ['$minutes', '$seconds'],
          )
        : LocaleKeys.features_vehicleStatus_duration_seconds.tr(
            args: ['$seconds'],
          );
  }

  static String rideMode({required int mode}) =>
      LocaleKeys.features_vehicleStatus_live_rideModeValue.tr(args: ['$mode']);

  static String code({required int code}) =>
      LocaleKeys.features_vehicleStatus_health_codeValue.tr(args: ['$code']);
}
