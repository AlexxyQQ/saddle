import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';

abstract final class NavigationFormat {
  static const int metersPerKilometer = 1000;
  static const int secondsPerMinute = 60;
  static const int minutesPerHour = 60;

  static String distance({required int meters}) => meters < metersPerKilometer
      ? LocaleKeys.features_dashboard_navigation_meters.tr(args: ['$meters'])
      : LocaleKeys.features_dashboard_navigation_kilometers.tr(
          args: [(meters / metersPerKilometer).toStringAsFixed(1)],
        );

  static String duration({required int seconds}) {
    final minutes = math.max(1, (seconds / secondsPerMinute).round());
    return minutes >= minutesPerHour
        ? LocaleKeys.features_dashboard_navigation_etaHours.tr(
            args: [
              '${minutes ~/ minutesPerHour}',
              '${minutes % minutesPerHour}',
            ],
          )
        : LocaleKeys.features_dashboard_navigation_eta.tr(args: ['$minutes']);
  }

  static String arrival({
    required int seconds,
    required DateTime now,
    required String locale,
  }) => DateFormat.jm(locale).format(now.add(Duration(seconds: seconds)));
}
