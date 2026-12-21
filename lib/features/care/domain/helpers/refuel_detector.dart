class RefuelDetector {
  RefuelDetector({int? level}) : _level = level;

  static const int jumpBars = 2;
  static const int holdMs = 10000;

  int? _level;
  int? _pending;
  int _pendingSince = 0;

  int? get baseline => _level;

  bool feed({required int? bars, required bool standing, required int now}) {
    if (bars == null) {
      return false;
    }
    final base = _level;
    if (base == null) {
      _level = bars;
      return false;
    }
    if (bars == base || bars == base + 1) {
      _pending = null;
      return false;
    }
    if (_pending != bars) {
      _pending = bars;
      _pendingSince = now;
      return false;
    }
    if (now - _pendingSince < holdMs) {
      return false;
    }
    final refuel = bars >= base + jumpBars && standing;
    if (bars < base || refuel) {
      _level = bars;
      _pending = null;
    }
    return refuel;
  }
}
