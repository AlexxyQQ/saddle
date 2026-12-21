import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/entities/service_entry.dart';
import '../../domain/enums/service_due_by.dart';

abstract final class ServiceGuideFormat {
  static String title({required ServiceEntry entry}) {
    if (entry.kind.isFree) {
      return LocaleKeys.features_care_guide_freeTitle.tr(
        args: ['${entry.sequence}'],
      );
    }
    return entry.status.isDone
        ? LocaleKeys.features_care_guide_lastTitle.tr()
        : LocaleKeys.features_care_guide_serviceTitle.tr(
            args: ['${entry.sequence}'],
          );
  }

  static String number({required int value, required String locale}) =>
      NumberFormat.decimalPattern(locale).format(value);

  static String date({required DateTime value, required String locale}) =>
      DateFormat.yMMMd(locale).format(value);

  static ServiceDueBy? mainMeasure({required ServiceEntry entry}) =>
      entry.dueBy ??
      (entry.kmLeft != null
          ? ServiceDueBy.km
          : entry.daysLeft != null
          ? ServiceDueBy.date
          : null);

  static int? mainValue({required ServiceEntry entry}) =>
      switch (mainMeasure(entry: entry)) {
        ServiceDueBy.km => entry.kmLeft,
        ServiceDueBy.date => entry.daysLeft,
        null => null,
      };

  static String? caption({required ServiceEntry entry}) {
    final value = mainValue(entry: entry);
    if (value == null) {
      return null;
    }
    final over = value < 0;
    return switch (mainMeasure(entry: entry)) {
      ServiceDueBy.km =>
        over
            ? LocaleKeys.features_care_guide_kmOverCaption.tr()
            : LocaleKeys.features_care_guide_kmLeftCaption.tr(),
      _ =>
        over
            ? LocaleKeys.features_care_guide_daysOverCaption.tr()
            : LocaleKeys.features_care_guide_daysLeftCaption.tr(),
    };
  }

  static String? leftText({
    required ServiceEntry entry,
    required String locale,
  }) {
    final km = entry.kmLeft;
    final days = entry.daysLeft;
    final parts = [
      if (km != null)
        (km < 0
                ? LocaleKeys.features_care_guide_kmOver
                : LocaleKeys.features_care_guide_kmLeft)
            .tr(
              args: [number(value: km.abs(), locale: locale)],
            ),
      if (days != null)
        (days < 0
                ? LocaleKeys.features_care_guide_daysOver
                : LocaleKeys.features_care_guide_daysLeft)
            .tr(
              args: [number(value: days.abs(), locale: locale)],
            ),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static String? dueText({
    required ServiceEntry entry,
    required String locale,
  }) {
    final km = entry.dueKm;
    final due = entry.dueDate;
    final parts = [
      if (km != null)
        LocaleKeys.features_care_guide_atKm.tr(
          args: [number(value: km, locale: locale)],
        ),
      if (due != null)
        LocaleKeys.features_care_guide_byDate.tr(
          args: [date(value: due, locale: locale)],
        ),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static String? doneText({
    required ServiceEntry entry,
    required String locale,
  }) {
    final km = entry.doneOdometerKm;
    final on = entry.doneDate;
    final parts = [
      if (km != null)
        LocaleKeys.features_care_guide_doneAt.tr(
          args: [number(value: km, locale: locale)],
        ),
      if (on != null)
        LocaleKeys.features_care_guide_doneOn.tr(
          args: [date(value: on, locale: locale)],
        ),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static String subtitle({
    required ServiceEntry entry,
    required String locale,
  }) =>
      (entry.status.isDone
          ? doneText(entry: entry, locale: locale)
          : leftText(entry: entry, locale: locale)) ??
      dueText(entry: entry, locale: locale) ??
      '';
}
