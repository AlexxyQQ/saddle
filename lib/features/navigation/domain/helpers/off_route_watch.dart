class OffRouteWatch {
  OffRouteWatch({
    this.thresholdM = defaultThresholdM,
    this.minFixes = defaultMinFixes,
    this.minSpanMs = defaultMinSpanMs,
  });

  static const double defaultThresholdM = 50;
  static const double maxAccuracyM = 100;
  static const int defaultMinFixes = 3;
  static const int defaultMinSpanMs = 5000;

  final double thresholdM;
  final int minFixes;
  final int minSpanMs;
  int _fixes = 0;
  int _since = 0;

  bool observe({
    required double lateralM,
    required double accuracyM,
    required int t,
  }) {
    if (accuracyM > maxAccuracyM) {
      return _fixes >= minFixes && t - _since >= minSpanMs;
    }
    if (lateralM - accuracyM <= thresholdM) {
      reset();
      return false;
    }
    if (_fixes == 0) {
      _since = t;
    }
    _fixes++;
    return _fixes >= minFixes && t - _since >= minSpanMs;
  }

  void reset() {
    _fixes = 0;
    _since = 0;
  }
}
