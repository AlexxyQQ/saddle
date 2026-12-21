class LowFuelWatch {
  LowFuelWatch({required int limitKm}) : _limitKm = limitKm;

  static const int lowBars = 1;
  static const int rearmKm = 15;
  static const int holdMs = 30000;

  final int _limitKm;
  bool _armed = true;
  int? _since;

  bool isLow({required int? rangeKm, required int? bars}) {
    if (rangeKm != null && rangeKm > 0) {
      return rangeKm <= _limitKm;
    }
    return bars != null && bars <= lowBars;
  }

  bool isRefilled({required int? rangeKm, required int? bars}) {
    if (rangeKm != null && rangeKm > 0) {
      return rangeKm > _limitKm + rearmKm;
    }
    return bars != null && bars > lowBars + 1;
  }

  bool feed({required int? rangeKm, required int? bars, required int now}) {
    if (isRefilled(rangeKm: rangeKm, bars: bars)) {
      _armed = true;
    }
    if (!_armed || !isLow(rangeKm: rangeKm, bars: bars)) {
      _since = null;
      return false;
    }
    final start = _since ??= now;
    if (now - start < holdMs) {
      return false;
    }
    _armed = false;
    _since = null;
    return true;
  }
}
