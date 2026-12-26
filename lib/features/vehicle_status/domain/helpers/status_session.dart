import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../entities/lap_record.dart';
import '../entities/track_records.dart';
import 'lap_tracker.dart';
import 'vehicle_model_status.dart';

class StatusSession {
  StatusSession({required TrackRecords records}) : _records = records;

  final LapTracker _laps = LapTracker();
  TrackRecords _records;
  int? _maxLeanAngle;
  bool _recordsChanged = false;

  int? get maxLeanAngle => _maxLeanAngle;

  List<LapRecord> get laps => _laps.laps;

  TrackRecords get records => _records;

  bool takeRecordsChange() {
    final changed = _recordsChanged;
    _recordsChanged = false;
    return changed;
  }

  void reset() {
    _laps.reset();
    _maxLeanAngle = null;
  }

  void observe({
    required VehicleTelemetry telemetry,
    required VehicleModel model,
  }) {
    if (!model.reportsStatus) {
      return;
    }
    final lean = telemetry.leanAngle;
    if (model.capabilities.leanAngle && lean != null) {
      final current = _maxLeanAngle;
      _maxLeanAngle = current == null || lean > current ? lean : current;
    }
    if (!model.hasTrackData) {
      return;
    }
    if (model.hasLapList) {
      _laps.feed(
        number: telemetry.lapNumber,
        timeCs: telemetry.lapTimeCs,
        trigger: telemetry.lapTrigger,
      );
    }
    final lapTimes = [
      telemetry.raceBestLapCs,
      ..._laps.laps.map((lap) => lap.timeCs),
    ].nonNulls.where((cs) => cs > 0);
    final improved = _records.improve(
      lapCs: lapTimes.isEmpty ? null : lapTimes.reduce(_min),
      zeroToSixtyTenths:
          telemetry.zeroToSixtyTenths ?? telemetry.raceZeroTo60Tenths,
      speedKmh: telemetry.raceTopSpeedKmh,
    );
    if (improved != _records) {
      _records = improved;
      _recordsChanged = true;
    }
  }

  static int _min(int a, int b) => a < b ? a : b;
}
