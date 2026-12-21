import 'entities/ride_activity.dart';

abstract final class RideMarker {
  static const String recording = 'REC';
  static const String location = 'GPS';
  static const String compactRecording = 'R';
  static const String compactLocation = 'G';

  static String of({required RideActivity activity, bool compact = false}) {
    if (!activity.recording) {
      return '';
    }
    if (compact) {
      return activity.location.recorded
          ? '$compactRecording$compactLocation'
          : compactRecording;
    }
    return activity.location.recorded ? '$recording $location' : recording;
  }

  static String append({
    required String line,
    required RideActivity activity,
    required int max,
  }) {
    final base = line.trim();
    final full = of(activity: activity);
    if (full.isEmpty) {
      return base;
    }
    if (base.isEmpty) {
      return _fit(base: base, marker: full, max: max);
    }
    if (base.length + 1 + full.length <= max) {
      return '$base $full';
    }
    return _fit(
      base: base,
      marker: of(activity: activity, compact: true),
      max: max,
    );
  }

  static String _fit({
    required String base,
    required String marker,
    required int max,
  }) {
    if (marker.length >= max) {
      return marker.substring(0, max);
    }
    if (base.isEmpty) {
      return marker;
    }
    final room = max - marker.length - 1;
    final kept = (base.length > room ? base.substring(0, room) : base)
        .trimRight();
    return kept.isEmpty ? marker : '$kept $marker';
  }
}
