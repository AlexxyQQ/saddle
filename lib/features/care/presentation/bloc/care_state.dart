import 'package:easy_localization/easy_localization.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../domain/entities/care_record.dart';
import '../../domain/entities/care_settings.dart';
import '../../domain/entities/care_snapshot.dart';
import '../../domain/entities/care_status.dart';
import '../../domain/entities/fill.dart';
import '../../domain/entities/fuel_span.dart';
import '../../domain/entities/service_plan.dart';
import '../../domain/enums/care_item.dart';
import '../../domain/helpers/care_math.dart';
import '../../domain/helpers/service_guide_builder.dart';
import '../enums/care_view_status.dart';
import '../formatters/care_format.dart';

part 'care_state.freezed.dart';

@freezed
abstract class CareState with _$CareState {
  const CareState._();

  const factory CareState({
    @Default(CareViewStatus.loading) CareViewStatus status,
    @Default(CareSnapshot()) CareSnapshot snapshot,
    @Default(CareSettings()) CareSettings settings,
    @Default(0) int serviceRecorded,
    Failure? failure,
    @Default('en_GB') String locale,
    @Default(DateTime.now) DateTime Function() now,
  }) = _CareState;

  String? get errorText => failure?.displayText;

  bool get ev => snapshot.ev;

  int? get odometerTenths => snapshot.odometerTenths;

  bool get canMarkDone => odometerTenths != null;

  List<CareStatus> get statuses => CareMath.statuses(
    records: snapshot.records,
    odometerTenths: odometerTenths,
    today: now(),
    ev: ev,
  );

  ServicePlan get servicePlan => ServiceGuideBuilder.build(
    specs: snapshot.specs,
    profile: snapshot.profile,
    vehicle: snapshot.vehicle,
    odometerKm: odometerTenths == null ? null : odometerTenths! ~/ 10,
    today: now(),
  );

  bool get canMarkServiceDone => canMarkDone && servicePlan.next != null;

  List<CareStatus> get documents =>
      statuses.where((status) => status.record.item.byDate).toList();

  CareRecord recordOf({required CareItem item}) =>
      snapshot.records.where((record) => record.item == item).firstOrNull ??
      CareRecord.initial(item: item);

  List<Fill> get fills => snapshot.fills;

  List<FuelSpan> get spans => CareMath.spans(fills: snapshot.fills);

  double? get averageKmpl => CareMath.averageKmpl(spans: spans);

  double? get costPerKm => CareMath.costPerKm(spans: spans);

  String get odometerText {
    final odo = odometerTenths;
    return odo == null
        ? LocaleKeys.features_care_noOdometer.tr()
        : LocaleKeys.features_care_odometer.tr(
            args: [CareFormat.decimal(value: odo / 10, locale: locale)],
          );
  }

  String get mileageText {
    final average = averageKmpl;
    return average == null
        ? LocaleKeys.features_care_mileageNone.tr()
        : LocaleKeys.features_care_mileageValue.tr(
            args: [CareFormat.decimal(value: average, locale: locale)],
          );
  }

  String? get lastMileageText {
    final last = spans.lastOrNull;
    return last == null
        ? null
        : LocaleKeys.features_care_lastMileage.tr(
            args: [CareFormat.decimal(value: last.kmpl, locale: locale)],
          );
  }

  String? get costText {
    final cost = costPerKm;
    return cost == null
        ? null
        : LocaleKeys.features_care_costPerKm.tr(
            args: [CareFormat.money(value: cost, locale: locale)],
          );
  }

  String get lowFuelText => LocaleKeys.features_care_lowFuelLimit.tr(
    args: ['${settings.clampedLowFuelKm}'],
  );

  String fillTitle({required Fill fill}) =>
      LocaleKeys.features_care_fillTitle.tr(
        args: [
          CareFormat.decimal(value: fill.odometerTenths / 10, locale: locale),
        ],
      );

  String fillDetail({required Fill fill}) {
    final litres = fill.litres;
    final cost = fill.cost;
    return [
      DateFormat.yMMMd(
        locale,
      ).format(DateTime.fromMillisecondsSinceEpoch(fill.t)),
      if (litres == null)
        LocaleKeys.features_care_fillNoLitres.tr()
      else
        LocaleKeys.features_care_fillLitresValue.tr(
          args: [CareFormat.decimal(value: litres, locale: locale)],
        ),
      if (cost != null)
        LocaleKeys.features_care_fillCostValue.tr(
          args: [CareFormat.money(value: cost, locale: locale)],
        ),
      if (fill.auto) LocaleKeys.features_care_fillDetected.tr(),
      if (!fill.full) LocaleKeys.features_care_fillPartial.tr(),
    ].join(' · ');
  }

  Fill? get pendingRefuel =>
      ev ? null : fills.where((fill) => fill.pendingLitres).firstOrNull;

  String? get pendingRefuelText {
    final pending = pendingRefuel;
    return pending == null
        ? null
        : LocaleKeys.features_care_pendingRefuel.tr(
            args: [
              CareFormat.decimal(
                value: pending.odometerTenths / 10,
                locale: locale,
              ),
            ],
          );
  }

  String? get doneNowText {
    final odo = odometerTenths;
    return odo == null
        ? null
        : LocaleKeys.features_care_itemDoneNow.tr(
            args: [CareFormat.decimal(value: odo / 10, locale: locale)],
          );
  }

  String fillEditLabel({required Fill fill}) =>
      LocaleKeys.features_care_editFillLabel.tr(
        args: [
          CareFormat.decimal(value: fill.odometerTenths / 10, locale: locale),
        ],
      );

  String fillDeleteLabel({required Fill fill}) =>
      LocaleKeys.features_care_deleteFill.tr(
        args: [
          CareFormat.decimal(value: fill.odometerTenths / 10, locale: locale),
        ],
      );

  double? get suggestedOdometerKm {
    final odo = odometerTenths;
    return odo == null ? null : odo / 10;
  }
}
