import '../enums/crash_verdict.dart';

class CrashDetector {
  static const double impactG = 5.0;
  static const double strongImpactG = 8.0;
  static const double ridingKmh = 10.0;
  static const double stoppedKmh = 5.0;
  static const double resumedKmh = 12.0;
  static const double stillDeviationG = 0.08;
  static const int preImpactMs = 5000;
  static const int settleMs = 3000;
  static const int giveUpMs = 10000;
  static const int speedMaxAgeMs = 3000;
  static const int minStillSamples = 2;
  static const int historyMs = 30000;

  final List<({int atMs, double kmh})> _speeds = [];
  final List<({int atMs, double deviationG})> _motion = [];
  ({int atMs, double peakG})? _impact;
  double? _preSpeedKmh;

  bool get isWatching => _impact != null;

  void addSpeed({required int atMs, required double kmh}) {
    _speeds.add((atMs: atMs, kmh: kmh));
    _prune(nowMs: atMs);
  }

  void addMotion({required int atMs, required double deviationG}) {
    _motion.add((atMs: atMs, deviationG: deviationG));
    _prune(nowMs: atMs);
  }

  void addImpact({required int atMs, required double peakG}) {
    if (peakG < impactG) {
      return;
    }
    final current = _impact;
    if (current != null) {
      if (peakG > current.peakG) {
        _impact = (atMs: current.atMs, peakG: peakG);
      }
      return;
    }
    _impact = (atMs: atMs, peakG: peakG);
    final before = _speeds
        .where((s) => s.atMs < atMs && s.atMs >= atMs - preImpactMs)
        .map((s) => s.kmh);
    _preSpeedKmh = before.isEmpty
        ? null
        : before.reduce((a, b) => a > b ? a : b);
  }

  void reset() {
    _speeds.clear();
    _motion.clear();
    _close();
  }

  CrashVerdict evaluate({required int nowMs}) {
    final impact = _impact;
    if (impact == null) {
      return CrashVerdict.none;
    }
    final pre = _preSpeedKmh;
    if (pre != null && pre < ridingKmh) {
      return _finish(CrashVerdict.notRiding);
    }
    final elapsed = nowMs - impact.atMs;
    if (elapsed < settleMs) {
      return CrashVerdict.watching;
    }
    final after = _speeds.where((s) => s.atMs >= impact.atMs).toList();
    final latest = after.isEmpty ? null : after.last;
    final fresh = latest != null && nowMs - latest.atMs <= speedMaxAgeMs;
    if (fresh) {
      if (latest.kmh >= resumedKmh) {
        return _finish(CrashVerdict.keptMoving);
      }
      final recent = after.where((s) => s.atMs >= nowMs - settleMs);
      if (recent.every((s) => s.kmh <= stoppedKmh) &&
          (pre != null || impact.peakG >= strongImpactG)) {
        return _finish(CrashVerdict.crash);
      }
    } else if (_phoneIsStill(afterMs: impact.atMs, nowMs: nowMs) &&
        impact.peakG >= strongImpactG) {
      return _finish(CrashVerdict.crash);
    }
    return elapsed >= giveUpMs
        ? _finish(CrashVerdict.inconclusive)
        : CrashVerdict.watching;
  }

  bool _phoneIsStill({required int afterMs, required int nowMs}) {
    final window = _motion.where(
      (m) => m.atMs >= nowMs - settleMs && m.atMs >= afterMs,
    );
    return window.length >= minStillSamples &&
        window.every((m) => m.deviationG <= stillDeviationG);
  }

  CrashVerdict _finish(CrashVerdict verdict) {
    _close();
    return verdict;
  }

  void _close() {
    _impact = null;
    _preSpeedKmh = null;
  }

  void _prune({required int nowMs}) {
    _speeds.removeWhere((s) => s.atMs < nowMs - historyMs);
    _motion.removeWhere((m) => m.atMs < nowMs - historyMs);
  }
}
