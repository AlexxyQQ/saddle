import 'package:easy_localization/easy_localization.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../../../core/services/vehicle/domain/entities/paired_vehicle.dart';
import '../../../../core/services/vehicle/domain/entities/range_estimate.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../../../../core/services/vehicle/domain/range_estimator.dart';
import '../../domain/entities/parked_spot.dart';
import '../models/range_reading.dart';
import '../models/range_smoother.dart';

part 'dashboard_state.freezed.dart';

@freezed
abstract class DashboardState with _$DashboardState {
  const DashboardState._();
  const factory DashboardState({
    @Default(false) bool loading,
    @Default(VehicleLinkStatus.disconnected) VehicleLinkStatus status,
    PairedVehicle? vehicle,
    VehicleTelemetry? telemetry,
    @Default(VehicleProfile()) VehicleProfile profile,
    DateTime? lastKnownAt,
    @Default(RangeSmoother()) RangeSmoother smoother,
    ParkedSpot? parked,
    Failure? failure,
    @Default('en_GB') String locale,
    @Default(DateTime.now) DateTime Function() now,
  }) = _DashboardState;
  String get title =>
      vehicle?.name ?? LocaleKeys.features_dashboard_vehicle.tr();
  String? get errorText => failure?.displayText;
  String get dash => LocaleKeys.features_dashboard_dash.tr();
  NumberFormat get number => NumberFormat.decimalPattern(locale);
  String _label(String key, int? value) =>
      value == null ? dash : key.tr(args: [number.format(value)]);
  String get odometerLabel => _label(
    LocaleKeys.features_dashboard_odometer,
    telemetry?.odometerKm?.floor(),
  );
  int get fuelBars => telemetry?.fuelGauge(model: model) ?? 0;
  int get fuelGaugeBars => model.fuelGaugeBars;
  bool get isFuelEmpty => telemetry?.fuelGauge(model: model) == 0;
  String get fuelLabel {
    if (telemetry?.fuelGauge(model: model) == null) {
      return LocaleKeys.features_dashboard_unknownFuel.tr();
    }
    if (isFuelEmpty) {
      return LocaleKeys.features_dashboard_fuelEmpty.tr();
    }
    return LocaleKeys.features_dashboard_fuel.tr(
      namedArgs: {
        'bars': number.format(fuelBars),
        'total': number.format(fuelGaugeBars),
      },
    );
  }

  String get mileage => _label(
    LocaleKeys.features_dashboard_economy,
    telemetry?.averageEconomyKmpl,
  );
  VehicleModel get model => VehicleModel.resolve(
    picked: vehicle?.picked,
    detected: vehicle?.detectedModel,
  );
  RangeEstimate? get rangeEstimate {
    final current = telemetry;
    return current == null
        ? null
        : RangeEstimator.estimate(
            telemetry: current,
            model: model,
            profile: profile,
          );
  }

  RangeReading? get liveRange {
    final current = telemetry;
    final estimate = rangeEstimate;
    return current == null || estimate == null
        ? null
        : RangeReading.from(
            estimate: estimate,
            fraction: RangeEstimator.fuelFraction(
              telemetry: current,
              model: model,
            ),
          );
  }

  RangeReading? get shownRange => smoother.shown ?? liveRange;

  bool get needsRangeSetup {
    final current = telemetry;
    if (current == null || rangeEstimate != null) {
      return false;
    }
    return model.ev
        ? current.evBatteryPercent != null
        : RangeEstimator.fuelFraction(telemetry: current, model: model) != null;
  }

  bool get showsRangeHero =>
      status == VehicleLinkStatus.connected &&
      (shownRange != null || needsRangeSetup);

  String get range => _label(
    LocaleKeys.features_dashboard_distance,
    rangeEstimate?.km ?? telemetry?.rangeKm,
  );
  String get place {
    final spot = parked;
    if (spot == null) {
      return LocaleKeys.features_dashboard_unrecorded.tr();
    }
    if (spot.place?.trim().isNotEmpty ?? false) {
      return spot.place!;
    }
    return LocaleKeys.features_dashboard_coords.tr(
      args: [
        spot.latitude.toStringAsFixed(5),
        spot.longitude.toStringAsFixed(5),
      ],
    );
  }

  String get age {
    final spot = parked;
    return spot == null ? '' : _ago(spot.parkedAt);
  }

  bool get isLastKnown => lastKnownAt != null;

  String? get lastKnownLabel {
    final at = lastKnownAt;
    return at == null
        ? null
        : LocaleKeys.features_dashboard_lastKnown.tr(args: [_ago(at)]);
  }

  String _ago(DateTime at) {
    final age = now().difference(at);
    if (age.inDays > 0) {
      return _label(LocaleKeys.features_dashboard_days, age.inDays);
    }
    if (age.inHours > 0) {
      return _label(LocaleKeys.features_dashboard_hours, age.inHours);
    }
    if (age.inMinutes > 0) {
      return _label(LocaleKeys.features_dashboard_minutes, age.inMinutes);
    }
    return LocaleKeys.features_dashboard_now.tr();
  }
}
