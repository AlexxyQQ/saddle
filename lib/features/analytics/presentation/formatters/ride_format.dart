import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart' show DateUtils;

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/entities/ride_record.dart';

abstract final class RideFormat {
  static const String none = '—';

  static String km({required double value, required String locale}) =>
      LocaleKeys.features_analytics_km.tr(
        args: [NumberFormat('0.0', locale).format(value)],
      );

  static String kmh({required num value, required String locale}) => LocaleKeys
      .features_analytics_kmh
      .tr(args: [NumberFormat('0', locale).format(value)]);

  static String kmpl({required num? value, required String locale}) =>
      value == null
      ? none
      : LocaleKeys.features_analytics_kmpl.tr(
          args: [NumberFormat('0.0', locale).format(value)],
        );

  static String count({required int value, required String locale}) =>
      LocaleKeys.features_analytics_count.tr(
        args: [NumberFormat.decimalPattern(locale).format(value)],
      );

  static String days({required int value}) =>
      LocaleKeys.features_analytics_days.tr(args: ['$value']);

  static String duration({required int seconds}) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0) {
      return LocaleKeys.features_analytics_hoursMinutes.tr(
        args: ['$hours', '$minutes'],
      );
    }
    return minutes > 0
        ? LocaleKeys.features_analytics_minutes.tr(args: ['$minutes'])
        : LocaleKeys.features_analytics_seconds.tr(args: ['$seconds']);
  }

  static String minutes({required double value}) =>
      LocaleKeys.features_analytics_minutes.tr(args: ['${value.round()}']);

  static String dateTime({required int ms, required String locale}) =>
      DateFormat.yMMMd(
        locale,
      ).add_jm().format(DateTime.fromMillisecondsSinceEpoch(ms));

  static String time({required int ms, required String locale}) =>
      DateFormat.jm(locale).format(DateTime.fromMillisecondsSinceEpoch(ms));

  static String since({required int ms, required String locale}) =>
      DateFormat.MMMd(
        locale,
      ).add_jm().format(DateTime.fromMillisecondsSinceEpoch(ms));

  static bool sameDay({required int a, required int b}) => DateUtils.isSameDay(
    DateTime.fromMillisecondsSinceEpoch(a),
    DateTime.fromMillisecondsSinceEpoch(b),
  );

  static String day({
    required int ms,
    required DateTime today,
    required String locale,
  }) {
    final date = DateUtils.dateOnly(DateTime.fromMillisecondsSinceEpoch(ms));
    final start = DateUtils.dateOnly(today);
    if (DateUtils.isSameDay(date, start)) {
      return LocaleKeys.features_analytics_dayToday.tr();
    }
    if (DateUtils.isSameDay(date, DateUtils.addDaysToDate(start, -1))) {
      return LocaleKeys.features_analytics_dayYesterday.tr();
    }
    return DateFormat.yMMMMEEEEd(locale).format(date);
  }

  static String listMeta({
    required RideRecord ride,
    required String locale,
    required bool withDate,
  }) => _meta(
    ride: ride,
    when: withDate
        ? dateTime(ms: ride.summary.start, locale: locale)
        : time(ms: ride.summary.start, locale: locale),
    locale: locale,
  );

  static String change({required double value, required String locale}) =>
      LocaleKeys.features_analytics_change.tr(
        args: [
          '${value >= 0 ? '+' : ''}'
              '${NumberFormat.percentPattern(locale).format(value)}',
        ],
      );

  static String title({required RideRecord ride, required String locale}) {
    final name = ride.name;
    final from = ride.fromPlace;
    final to = ride.toPlace;
    if (name != null && name.isNotEmpty) {
      return name;
    }
    if (ride.unconnected) {
      return LocaleKeys.features_analytics_unconnectedRide.tr();
    }
    if (from != null && to != null && from != to) {
      return LocaleKeys.features_analytics_rideFromTo.tr(args: [from, to]);
    }
    if (from != null) {
      return LocaleKeys.features_analytics_rideFrom.tr(args: [from]);
    }
    return dateTime(ms: ride.summary.start, locale: locale);
  }

  static String meta({required RideRecord ride, required String locale}) =>
      _meta(
        ride: ride,
        when: dateTime(ms: ride.summary.start, locale: locale),
        locale: locale,
      );

  static String _meta({
    required RideRecord ride,
    required String when,
    required String locale,
  }) {
    final distance = km(value: ride.summary.distanceKm, locale: locale);
    return ride.unconnected
        ? LocaleKeys.features_analytics_rideMetaUntimed.tr(
            args: [when, distance],
          )
        : LocaleKeys.features_analytics_rideMeta.tr(
            args: [
              when,
              distance,
              duration(seconds: ride.summary.durationS),
            ],
          );
  }
}
