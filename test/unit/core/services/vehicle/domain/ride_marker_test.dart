import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/frame_builder.dart';
import 'package:saddle/core/services/vehicle/data/helpers/text_frames.dart';
import 'package:saddle/core/services/vehicle/domain/entities/ride_activity.dart';
import 'package:saddle/core/services/vehicle/domain/enums/ride_location_state.dart';
import 'package:saddle/core/services/vehicle/domain/ride_marker.dart';

void main() {
  const max = FrameBuilder.textMax;
  RideActivity riding(RideLocationState location) =>
      RideActivity(recording: true, location: location);

  group('of', () {
    test('is empty while no ride is recorded', () {
      expect(RideMarker.of(activity: const RideActivity()), isEmpty);
      expect(
        RideMarker.of(
          activity: const RideActivity(location: RideLocationState.fixed),
        ),
        isEmpty,
      );
    });

    test('adds G only while the location has a fix', () {
      expect(RideMarker.of(activity: riding(RideLocationState.fixed)), 'R G');
      for (final location in [
        RideLocationState.acquiring,
        RideLocationState.lost,
        RideLocationState.denied,
      ]) {
        expect(RideMarker.of(activity: riding(location)), 'R');
      }
    });

    test('only uses characters the display renders', () {
      for (final location in RideLocationState.values) {
        final marker = RideMarker.of(activity: riding(location));
        expect(TextFrames.displayText(value: marker), marker);
      }
    });
  });

  group('append', () {
    test('leaves the line alone when not recording', () {
      expect(
        RideMarker.append(
          line: '180 km',
          activity: const RideActivity(),
          max: max,
        ),
        '180 km',
      );
    });

    test('appends the marker when it fits', () {
      expect(
        RideMarker.append(
          line: '180 km',
          activity: riding(RideLocationState.fixed),
          max: max,
        ),
        '180 km R G',
      );
    });

    test('shows the marker alone on an empty line', () {
      expect(
        RideMarker.append(
          line: '  ',
          activity: riding(RideLocationState.acquiring),
          max: max,
        ),
        'R',
      );
    });

    test('trims a long line to keep the marker', () {
      final line = RideMarker.append(
        line: 'Good morning Ayaan',
        activity: riding(RideLocationState.fixed),
        max: max,
      );
      expect(line, 'Good morning R G');
      expect(line.length, lessThanOrEqualTo(max));
    });

    test('keeps the whole line when the marker just fits', () {
      expect(
        RideMarker.append(
          line: 'Ride safe today',
          activity: riding(RideLocationState.lost),
          max: max,
        ),
        'Ride safe today R',
      );
    });
  });
}
