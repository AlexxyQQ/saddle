import 'dart:math' as math;

import 'entities/fuel_anchor.dart';
import 'entities/range_estimate.dart';
import 'entities/vehicle_profile.dart';
import 'entities/vehicle_telemetry.dart';
import 'enums/range_source.dart';
import 'enums/vehicle_model.dart';

abstract final class RangeEstimator {
  static const int maxClusterKm = 999;
  static const double minEconomyKmpl = 1;
  static const double maxEconomyKmpl = 200;
  static const double gaugeSlackBars = 0.75;
  static const int gaugeSlackPercent = 5;
  static const int rollbackToleranceTenths = 20;

  static RangeEstimate? estimate({
    required VehicleTelemetry telemetry,
    required VehicleModel model,
    required VehicleProfile profile,
  }) {
    final live = telemetry.rangeEstimate;
    if (live != null) {
      return live;
    }
    return model.ev
        ? _electric(telemetry: telemetry, model: model, profile: profile)
        : _fuel(telemetry: telemetry, model: model, profile: profile);
  }

  static RangeEstimate? clusterRange({required VehicleTelemetry telemetry}) {
    final km = telemetry.rangeKm;
    return km != null && km > 0 && km <= maxClusterKm
        ? RangeEstimate(km: km, source: RangeSource.cluster)
        : null;
  }

  static RangeEstimate fuelRange({
    required double litres,
    required double kmpl,
    required RangeSource source,
  }) => RangeEstimate(km: _round(litres * kmpl), source: source);

  static int? gaugeReading({
    required VehicleTelemetry telemetry,
    required VehicleModel model,
  }) => model.fuelPercent
      ? telemetry.fuelPercent(model: model)
      : telemetry.fuelGauge(model: model);

  static double readingFraction({
    required int reading,
    required VehicleModel model,
  }) {
    if (model.fuelPercent) {
      return reading / 100;
    }
    return reading <= 0 ? 0 : (reading - 0.5) / model.fuelGaugeBars;
  }

  static double? fuelFraction({
    required VehicleTelemetry telemetry,
    required VehicleModel model,
  }) {
    final reading = gaugeReading(telemetry: telemetry, model: model);
    return reading == null
        ? null
        : readingFraction(reading: reading, model: model);
  }

  static ({double low, double high}) gaugeBand({
    required int reading,
    required VehicleModel model,
    required double tank,
  }) {
    if (reading <= 0) {
      return (low: 0, high: 0);
    }
    final (low, high) = model.fuelPercent
        ? (
            (reading - gaugeSlackPercent) / 100,
            (reading + gaugeSlackPercent) / 100,
          )
        : (
            (reading - 1 - gaugeSlackBars) / model.fuelGaugeBars,
            (reading + gaugeSlackBars) / model.fuelGaugeBars,
          );
    return (low: low.clamp(0, 1) * tank, high: high.clamp(0, 1) * tank);
  }

  static bool rolledBack({
    required FuelAnchor anchor,
    required int odometerTenths,
  }) => odometerTenths < anchor.odometerTenths - rollbackToleranceTenths;

  static double litresLeft({
    required FuelAnchor anchor,
    required int odometerTenths,
    required double kmpl,
    required double tank,
  }) {
    final km = math.max(0, odometerTenths - anchor.odometerTenths) / 10;
    return (anchor.litres - km / kmpl).clamp(0, tank).toDouble();
  }

  static double? tankLitres({
    required VehicleModel model,
    required VehicleProfile profile,
  }) => _positive(profile.tankLitres) ?? model.specs.tankLitres;

  static (double?, RangeSource) economy({
    required VehicleTelemetry telemetry,
    required VehicleModel model,
    required VehicleProfile profile,
  }) {
    final rated = _positive(profile.ratedKmpl) ?? model.specs.typicalKmpl;
    return switch ((profile.learnedKmpl, telemetry.averageEconomyKmpl, rated)) {
      (final double value, _, _) when _valid(value) => (
        value,
        RangeSource.fuelLog,
      ),
      (_, final int value, _) when _valid(value.toDouble()) => (
        value.toDouble(),
        RangeSource.clusterEconomy,
      ),
      (_, _, final double value) when _valid(value) => (
        value,
        RangeSource.profile,
      ),
      _ => (null, RangeSource.profile),
    };
  }

  static RangeEstimate? _electric({
    required VehicleTelemetry telemetry,
    required VehicleModel model,
    required VehicleProfile profile,
  }) {
    final cluster = clusterRange(telemetry: telemetry);
    if (cluster != null) {
      return cluster;
    }
    final percent = telemetry.evBatteryPercent;
    final full = profile.fullRangeKm ?? model.specs.fullRangeKm;
    if (percent == null || percent < 0 || percent > 100) {
      return null;
    }
    if (full == null || !full.isFinite || full <= 0) {
      return null;
    }
    return RangeEstimate(
      km: _round(percent / 100 * full),
      source: RangeSource.profile,
    );
  }

  static RangeEstimate? _fuel({
    required VehicleTelemetry telemetry,
    required VehicleModel model,
    required VehicleProfile profile,
  }) {
    final tank = tankLitres(model: model, profile: profile);
    final (kmpl, source) = economy(
      telemetry: telemetry,
      model: model,
      profile: profile,
    );
    if (tank == null || kmpl == null) {
      return clusterRange(telemetry: telemetry);
    }
    final reading = gaugeReading(telemetry: telemetry, model: model);
    final odometer = telemetry.odometerTenths;
    final anchor = profile.fuelAnchor;
    if (anchor != null &&
        odometer != null &&
        !rolledBack(anchor: anchor, odometerTenths: odometer)) {
      var litres = litresLeft(
        anchor: anchor,
        odometerTenths: odometer,
        kmpl: kmpl,
        tank: tank,
      );
      if (reading != null) {
        final band = gaugeBand(reading: reading, model: model, tank: tank);
        litres = litres.clamp(band.low, band.high);
      }
      return fuelRange(litres: litres, kmpl: kmpl, source: source);
    }
    if (reading == null) {
      return clusterRange(telemetry: telemetry);
    }
    return fuelRange(
      litres: readingFraction(reading: reading, model: model) * tank,
      kmpl: kmpl,
      source: source,
    );
  }

  static double? _positive(double? value) =>
      value != null && value.isFinite && value > 0 ? value : null;

  static bool _valid(double kmpl) =>
      kmpl >= minEconomyKmpl && kmpl <= maxEconomyKmpl;

  static int _round(double km) => km <= 0 ? 0 : km.round();
}
