abstract final class CrashSpeedPicker {
  static const int maxAgeMs = 3000;

  static ({double kmh, int atMs})? pick({
    required double? linkKmh,
    required int? linkAtMs,
    required double? gpsKmh,
    required int? gpsAtMs,
    required int nowMs,
  }) {
    if (linkKmh != null && linkAtMs != null && nowMs - linkAtMs <= maxAgeMs) {
      return (kmh: linkKmh, atMs: linkAtMs);
    }
    if (gpsKmh != null && gpsAtMs != null && nowMs - gpsAtMs <= maxAgeMs) {
      return (kmh: gpsKmh, atMs: gpsAtMs);
    }
    return null;
  }
}
