import '../../../../core/services/vehicle/domain/enums/lap_trigger.dart';
import '../entities/lap_record.dart';

class LapTracker {
  final List<LapRecord> _laps = [];
  int? _open;
  int _openTimeCs = 0;
  int? _closed;

  List<LapRecord> get laps => List.unmodifiable(_laps);

  void feed({
    required int? number,
    required int? timeCs,
    required LapTrigger? trigger,
  }) {
    if (number == null) {
      return;
    }
    final open = _open;
    if (open != null && number != open) {
      _close();
    }
    if (_open == null) {
      if (number == _closed && trigger != LapTrigger.start) {
        return;
      }
      _open = number;
      _openTimeCs = 0;
    }
    if (timeCs != null && timeCs > 0) {
      _openTimeCs = timeCs;
    }
    if (trigger == LapTrigger.stop) {
      _close();
    }
  }

  void reset() {
    _laps.clear();
    _open = null;
    _openTimeCs = 0;
    _closed = null;
  }

  void _close() {
    final number = _open;
    if (number == null) {
      return;
    }
    if (_openTimeCs > 0) {
      _laps.add(LapRecord(number: number, timeCs: _openTimeCs));
    }
    _closed = number;
    _open = null;
    _openTimeCs = 0;
  }
}
