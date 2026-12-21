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

    test('adds GPS only while the location has a fix', () {
      expect(
        RideMarker.of(activity: riding(RideLocationState.fixed)),
        'REC GPS',
      );
      for (final location in [
        RideLocationState.acquiring,
        RideLocationState.lost,
        RideLocationState.denied,
      ]) {
        expect(RideMarker.of(activity: riding(location)), 'REC');
      }
    });

    test('has a compact form', () {
      expect(
        RideMarker.of(activity: riding(RideLocationState.fixed), compact: true),
        'RG',
      );
      expect(
        RideMarker.of(activity: riding(RideLocationState.lost), compact: true),
        'R',
      );
    });

    test('only uses characters the display renders', () {
      for (final location in RideLocationState.values) {
        for (final compact in [false, true]) {
          final marker = RideMarker.of(
            activity: riding(location),
            compact: compact,
          );
          expect(TextFrames.displayText(value: marker), marker);
        }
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

    test('appends the full marker when it fits', () {
      expect(
        RideMarker.append(
          line: '180 km',
          activity: riding(RideLocationState.fixed),
          max: max,
        ),
        '180 km REC GPS',
      );
    });

    test('shows the marker alone on an empty line', () {
      expect(
        RideMarker.append(
          line: '  ',
          activity: riding(RideLocationState.acquiring),
          max: max,
        ),
        'REC',
      );
    });

    test('switches to the compact marker and trims a long line', () {
      final line = RideMarker.append(
        line: 'Good morning Ayaan',
        activity: riding(RideLocationState.fixed),
        max: max,
      );
      expect(line, 'Good morning A RG');
      expect(line.length, lessThanOrEqualTo(max));
    });

    test('keeps the compact marker when the line is just short of full', () {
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
