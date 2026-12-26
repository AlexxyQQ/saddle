import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/navigation/domain/entities/geo_point.dart';
import 'package:saddle/features/navigation/domain/helpers/route_tracker.dart';

import '../../support/test_routes.dart';

void main() {
  late RouteTracker tracker;

  setUp(() => tracker = RouteTracker(route: TestRoutes.meridian()));

  GeoPoint at(double index, {double lonOffset = 0}) => GeoPoint(
    latitude: 27 + index * TestRoutes.stepDegrees,
    longitude: 85 + lonOffset,
  );

  test('total length is the sum of the segments', () {
    expect(tracker.totalM, closeTo(10 * TestRoutes.stepM, 1));
  });

  test('at the start nothing has been travelled', () {
    final progress = tracker.project(position: at(0));
    expect(progress.alongM, closeTo(0, 0.5));
    expect(progress.lateralM, closeTo(0, 0.5));
    expect(progress.remainingM, closeTo(tracker.totalM, 1));
  });

  test('progress follows the position along the route', () {
    final progress = tracker.project(position: at(2.5));
    expect(progress.segment, 2);
    expect(progress.alongM, closeTo(2.5 * TestRoutes.stepM, 1));
    expect(progress.remainingM, closeTo(7.5 * TestRoutes.stepM, 1));
  });

  test('a position beside the road reports its distance from it', () {
    final progress = tracker.project(position: at(3, lonOffset: 0.0005));
    expect(progress.lateralM, closeTo(49.6, 1));
    expect(progress.alongM, closeTo(3 * TestRoutes.stepM, 1));
  });

  test('a jump far along the route is found by the wide search', () {
    tracker.project(position: at(0.5));
    final progress = tracker.project(position: at(9));
    expect(progress.alongM, closeTo(9 * TestRoutes.stepM, 1));
    expect(progress.lateralM, closeTo(0, 1));
  });

  test('past the end the remaining distance is zero', () {
    final progress = tracker.project(position: at(12));
    expect(progress.remainingM, closeTo(0, 0.5));
  });

  test('the next step is the next manoeuvre ahead', () {
    final step = tracker.stepFor(progress: tracker.project(position: at(2.5)));
    expect(step.maneuver, Maneuver.left);
    expect(step.instruction, 'Turn left onto Ring Road.');
    expect(step.distanceToTurnM, closeTo(2.5 * TestRoutes.stepM, 1));
    expect(step.distanceLeftM, closeTo(7.5 * TestRoutes.stepM, 1));
    expect(step.etaSeconds, closeTo(90, 1));
  });

  test('once the turn is passed the destination is next', () {
    final step = tracker.stepFor(progress: tracker.project(position: at(6)));
    expect(step.maneuver, Maneuver.destination);
    expect(step.distanceToTurnM, closeTo(4 * TestRoutes.stepM, 1));
  });

  test('a route without manoeuvres still reports the remaining distance', () {
    final bare = RouteTracker(
      route: TestRoutes.meridian().copyWith(maneuvers: const []),
    );
    final step = bare.stepFor(progress: bare.project(position: at(5)));
    expect(step.maneuver, Maneuver.destination);
    expect(step.distanceToTurnM, step.distanceLeftM);
  });

  group('arrival', () {
    test('within 25 m of the end with a good fix', () {
      expect(RouteTracker.arrived(remainingM: 20, accuracyM: 5), isTrue);
      expect(RouteTracker.arrived(remainingM: 30, accuracyM: 5), isFalse);
    });

    test('a poor fix widens the radius up to 60 m', () {
      expect(RouteTracker.arrived(remainingM: 45, accuracyM: 45), isTrue);
      expect(RouteTracker.arrived(remainingM: 70, accuracyM: 90), isFalse);
    });
  });
}
