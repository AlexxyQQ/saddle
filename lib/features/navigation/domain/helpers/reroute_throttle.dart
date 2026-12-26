import 'dart:math' as math;

class RerouteThrottle {
  RerouteThrottle({
    this.minGapMs = defaultMinGapMs,
    this.maxGapMs = defaultMaxGapMs,
  });

  static const int defaultMinGapMs = 15000;
  static const int defaultMaxGapMs = 60000;
  static const int maxFailures = 8;

  final int minGapMs;
  final int maxGapMs;
  int _failures = 0;
  int _nextAt = 0;

  bool allow({required int now}) => now >= _nextAt;

  void attempted({required int now}) => _wait(now: now);

  void failed({required int now}) {
    _failures = math.min(_failures + 1, maxFailures);
    _wait(now: now);
  }

  void succeeded() => _failures = 0;

  void _wait({required int now}) {
    final gap = minGapMs * math.pow(2, _failures).toInt();
    _nextAt = now + math.min(gap, maxGapMs);
  }
}
