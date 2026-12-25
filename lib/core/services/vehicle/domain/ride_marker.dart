import 'entities/ride_activity.dart';

abstract final class RideMarker {
  static const String recording = 'R';
  static const String location = 'G';

  static String of({required RideActivity activity}) {
    if (!activity.recording) {
      return '';
    }
    // A space, not a hyphen: the display cannot show punctuation.
    return activity.location.recorded ? '$recording $location' : recording;
  }

  static String append({
    required String line,
    required RideActivity activity,
    required int max,
  }) {
    final base = line.trim();
    final marker = of(activity: activity);
    return marker.isEmpty ? base : _fit(base: base, marker: marker, max: max);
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
