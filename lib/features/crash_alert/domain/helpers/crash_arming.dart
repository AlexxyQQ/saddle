class CrashArming {
  static const int graceMs = 30000;

  int? _lastMovingAtMs;

  bool update({
    required bool connected,
    required double? speedKmh,
    required double movingKmh,
    required int nowMs,
  }) {
    if (speedKmh != null && speedKmh >= movingKmh) {
      _lastMovingAtMs = nowMs;
      return true;
    }
    if (connected && speedKmh == null) {
      return true;
    }
    final last = _lastMovingAtMs;
    return last != null && nowMs - last <= graceMs;
  }

  void reset() => _lastMovingAtMs = null;
}
