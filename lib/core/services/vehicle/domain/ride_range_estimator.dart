import 'dart:math' as math;

import 'entities/fuel_anchor.dart';
import 'entities/range_estimate.dart';
import 'entities/vehicle_profile.dart';
import 'entities/vehicle_telemetry.dart';
import 'enums/range_source.dart';
import 'enums/vehicle_model.dart';
import 'range_estimator.dart';

typedef RideRange = ({RangeEstimate? estimate, FuelAnchor? anchor});

class RideRangeEstimator {
  static const Duration gaugeHold = Duration(seconds: 10);
  static const Duration rollbackHold = Duration(seconds: 10);
  static const int refuelBars = 2;
  static const int refuelPercent = 15;

  final _written = <FuelAnchor>[];
  String? _bike;
  VehicleModel? _model;
  FuelAnchor? _anchor;
  FuelAnchor? _stored;
  FuelAnchor? _unsaved;
  double? _kmpl;
  RangeSource _source = RangeSource.profile;
  (double?, double?, double?)? _inputs;
  int? _odometer;
  int? _gauge;
  int? _pending;
  DateTime? _pendingSince;
  DateTime? _rollbackSince;
  RangeEstimate? _shown;
  bool _gap = false;
  bool _anchorIsNewer = false;
  bool _refuelled = false;

  void adopt({required String? bike, required VehicleProfile profile}) {
    final stored = profile.fuelAnchor;
    if (bike != _bike || stored == _stored) {
      return;
    }
    _stored = stored;
    final own = stored == null ? -1 : _written.indexOf(stored);
    if (own >= 0) {
      _written.removeRange(0, own + 1);
      return;
    }
    _written.clear();
    final anchor = _anchor;
    if (_refuelled &&
        anchor != null &&
        stored != null &&
        !_fitsGauge(anchor: stored, profile: profile)) {
      _unsaved = anchor;
      _written.add(anchor);
      return;
    }
    _anchor = stored;
    _anchorIsNewer = true;
    _unsaved = null;
  }

  void suspend() {
    _gap = true;
    _rollbackSince = null;
    _pending = null;
    _anchorIsNewer = false;
    _refuelled = false;
  }

  RideRange update({
    required String? bike,
    required VehicleTelemetry telemetry,
    required VehicleModel model,
    required VehicleProfile profile,
    required DateTime now,
  }) {
    if (bike != _bike || model != _model) {
      _reset();
      _bike = bike;
      _model = model;
    }
    if (model.ev) {
      return (
        estimate: RangeEstimator.estimate(
          telemetry: telemetry,
          model: model,
          profile: profile,
        ),
        anchor: null,
      );
    }
    adopt(bike: bike, profile: profile);
    _readEconomy(telemetry: telemetry, model: model, profile: profile);
    final tank = RangeEstimator.tankLitres(model: model, profile: profile);
    final kmpl = _kmpl;
    if (tank == null || kmpl == null) {
      return (
        estimate: RangeEstimator.clusterRange(telemetry: telemetry),
        anchor: null,
      );
    }
    final reading = RangeEstimator.gaugeReading(
      telemetry: telemetry,
      model: model,
    );
    final odometer = telemetry.odometerTenths;
    final anchor = _anchor;
    if (anchor != null &&
        odometer != null &&
        RangeEstimator.rolledBack(anchor: anchor, odometerTenths: odometer)) {
      final since = _rollbackSince ??= now;
      if (now.difference(since) < rollbackHold) {
        return (estimate: _shown, anchor: null);
      }
      _anchor = null;
    }
    _rollbackSince = null;
    _odometer = odometer ?? _odometer;
    if (reading != null && odometer != null) {
      _settle(
        reading: reading,
        odometer: odometer,
        model: model,
        tank: tank,
        kmpl: kmpl,
        now: now,
      );
    }
    final gauge = _gauge;
    if (_anchor == null && odometer != null && gauge != null && !_gap) {
      _reanchor(
        odometer: odometer,
        litres:
            RangeEstimator.readingFraction(reading: gauge, model: model) * tank,
      );
    }
    final unsaved = _unsaved;
    _unsaved = null;
    final shown = _estimate(
      telemetry: telemetry,
      reading: reading,
      model: model,
      tank: tank,
      kmpl: kmpl,
    );
    _shown = shown;
    return (estimate: shown, anchor: unsaved);
  }

  RangeEstimate? _estimate({
    required VehicleTelemetry telemetry,
    required int? reading,
    required VehicleModel model,
    required double tank,
    required double kmpl,
  }) {
    final gauge = _gap || _gauge == null ? reading : _gauge;
    final odometer = telemetry.odometerTenths;
    final anchor = _anchor;
    if (anchor != null && odometer != null) {
      var litres = RangeEstimator.litresLeft(
        anchor: anchor,
        odometerTenths: odometer,
        kmpl: kmpl,
        tank: tank,
      );
      if (gauge != null) {
        final band = RangeEstimator.gaugeBand(
          reading: gauge,
          model: model,
          tank: tank,
        );
        litres = litres.clamp(band.low, band.high);
      }
      return RangeEstimator.fuelRange(
        litres: litres,
        kmpl: kmpl,
        source: _source,
      );
    }
    if (gauge != null) {
      return RangeEstimator.fuelRange(
        litres:
            RangeEstimator.readingFraction(reading: gauge, model: model) * tank,
        kmpl: kmpl,
        source: _source,
      );
    }
    if (anchor != null && odometer == null) {
      return null;
    }
    return RangeEstimator.clusterRange(telemetry: telemetry);
  }

  void _readEconomy({
    required VehicleTelemetry telemetry,
    required VehicleModel model,
    required VehicleProfile profile,
  }) {
    final inputs = (profile.learnedKmpl, profile.ratedKmpl, profile.tankLitres);
    final (kmpl, source) = RangeEstimator.economy(
      telemetry: telemetry,
      model: model,
      profile: profile,
    );
    if (_kmpl == null ||
        inputs != _inputs ||
        kmpl != null && source.outranks(other: _source)) {
      _kmpl = kmpl;
      _source = source;
      _inputs = inputs;
    }
  }

  void _settle({
    required int reading,
    required int odometer,
    required VehicleModel model,
    required double tank,
    required double kmpl,
    required DateTime now,
  }) {
    final previous = _gauge;
    final anchor = _anchor;
    final litres = anchor == null
        ? null
        : RangeEstimator.litresLeft(
            anchor: anchor,
            odometerTenths: odometer,
            kmpl: kmpl,
            tank: tank,
          );
    final band = RangeEstimator.gaugeBand(
      reading: reading,
      model: model,
      tank: tank,
    );
    if (reading == previous && !_gap) {
      if (litres == null || litres <= band.high) {
        _pending = null;
      } else if (_held(reading: reading, now: now)) {
        _reanchor(odometer: odometer, litres: band.high);
        _pending = null;
      }
      return;
    }
    final fits = litres != null && litres >= band.low && litres <= band.high;
    final wasEmpty = previous == 0 || anchor?.litres == 0;
    final refuel =
        reading > 0 && wasEmpty ||
        previous != null &&
            reading - previous >=
                (model.fuelPercent ? refuelPercent : refuelBars);
    final agrees = reading > 0 && !refuel && (litres == null || fits);
    if ((!agrees || previous != null && !_gap) &&
        !_held(reading: reading, now: now)) {
      return;
    }
    final middle =
        RangeEstimator.readingFraction(reading: reading, model: model) * tank;
    if (litres == null) {
      _reanchor(odometer: odometer, litres: middle);
    } else if (refuel) {
      final above =
          litres >
          RangeEstimator.gaugeBand(
            reading: previous ?? 0,
            model: model,
            tank: tank,
          ).high;
      if (!(fits && litres > 0 && (_anchorIsNewer || above))) {
        _reanchor(odometer: odometer, litres: middle);
      }
    } else {
      var held = litres;
      if (previous != null && !_gap && !_anchorIsNewer) {
        final old = RangeEstimator.gaugeBand(
          reading: previous,
          model: model,
          tank: tank,
        );
        held = held.clamp(old.low, old.high);
      }
      final next = math.min(held, band.high);
      if (previous != null && reading != previous || next != litres) {
        _reanchor(odometer: odometer, litres: next);
      }
    }
    _gauge = reading;
    _gap = false;
    _anchorIsNewer = false;
    _refuelled = refuel;
    _pending = null;
  }

  bool _held({required int reading, required DateTime now}) {
    if (_pending != reading) {
      _pending = reading;
      _pendingSince = now;
      return false;
    }
    return now.difference(_pendingSince!) >= gaugeHold;
  }

  bool _fitsGauge({
    required FuelAnchor anchor,
    required VehicleProfile profile,
  }) {
    final model = _model;
    final gauge = _gauge;
    final odometer = _odometer;
    final kmpl = _kmpl;
    if (model == null || gauge == null || odometer == null || kmpl == null) {
      return true;
    }
    final tank = RangeEstimator.tankLitres(model: model, profile: profile);
    if (tank == null) {
      return true;
    }
    final litres = RangeEstimator.litresLeft(
      anchor: anchor,
      odometerTenths: odometer,
      kmpl: kmpl,
      tank: tank,
    );
    final band = RangeEstimator.gaugeBand(
      reading: gauge,
      model: model,
      tank: tank,
    );
    return litres >= band.low && litres <= band.high;
  }

  void _reanchor({required int odometer, required double litres}) {
    final next = FuelAnchor(odometerTenths: odometer, litres: litres);
    if (next == _anchor) {
      return;
    }
    _anchor = next;
    _unsaved = next;
    _written.add(next);
  }

  void _reset() {
    _written.clear();
    _anchor = null;
    _stored = null;
    _unsaved = null;
    _odometer = null;
    _kmpl = null;
    _source = RangeSource.profile;
    _inputs = null;
    _gauge = null;
    _pending = null;
    _pendingSince = null;
    _rollbackSince = null;
    _shown = null;
    _gap = false;
    _anchorIsNewer = false;
    _refuelled = false;
  }
}
