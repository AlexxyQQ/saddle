import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/error/typedef.dart';
import 'package:saddle/core/services/vehicle/domain/entities/nav_step.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/analytics/domain/entities/geo_fix.dart';
import 'package:saddle/features/navigation/data/services/location_navigation_guidance.dart';
import 'package:saddle/features/navigation/domain/entities/geo_point.dart';
import 'package:saddle/features/navigation/domain/entities/nav_route.dart';
import 'package:saddle/features/navigation/domain/entities/place.dart';
import 'package:saddle/features/navigation/domain/enums/guidance_status.dart';
import 'package:saddle/features/navigation/domain/params/plan_route_params.dart';
import 'package:saddle/features/navigation/domain/params/search_places_params.dart';
import 'package:saddle/features/navigation/domain/params/start_guidance_params.dart';
import 'package:saddle/features/navigation/domain/repositories/navigation_repository.dart';
import 'package:saddle/features/navigation/domain/services/navigation_location.dart';
import 'package:saddle/features/ride_assist/domain/services/navigation_session.dart';

import '../../support/test_routes.dart';

class _Location implements INavigationLocation {
  StreamController<GeoFix> fixes = StreamController<GeoFix>.broadcast(
    sync: true,
  );
  final reopen = StreamController<void>.broadcast(sync: true);
  int opens = 0;

  Future<void> close() async {
    await fixes.close();
    await reopen.close();
  }

  @override
  Stream<GeoFix> watchFixes() {
    opens++;
    return fixes.stream;
  }

  @override
  Stream<void> watchReopen() => reopen.stream;

  @override
  Future<GeoFix?> current() async => null;
}

class _Repository implements INavigationRepository {
  Either<Failure, NavRoute> answer = Right(TestRoutes.meridian());
  final requests = <PlanRouteParams>[];

  @override
  ResultFuture<NavRoute> planRoute({required PlanRouteParams params}) async {
    requests.add(params);
    return answer;
  }

  @override
  ResultFuture<List<Place>> searchPlaces({
    required SearchPlacesParams params,
  }) async => const Right([]);
}

class _Display implements INavigationSession {
  final steps = <NavStep>[];
  int ended = 0;

  @override
  NavStep? get current => steps.lastOrNull;

  @override
  Stream<NavStep?> watch() => const Stream.empty();

  @override
  void start() {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> guide({required NavStep step}) async => steps.add(step);

  @override
  Future<void> endGuidance() async => ended++;
}

void main() {
  const destination = Place(
    name: 'Patan',
    point: GeoPoint(latitude: 27.01, longitude: 85),
  );
  late _Location location;
  late _Repository repository;
  late _Display display;

  LocationNavigationGuidance guidance(FakeAsync async) =>
      LocationNavigationGuidance(
        location: location,
        repository: repository,
        display: display,
        clock: () => DateTime.fromMillisecondsSinceEpoch(0).add(async.elapsed),
      );

  StartGuidanceParams params() => StartGuidanceParams(
    route: TestRoutes.meridian(),
    destination: destination,
  );

  void fix(
    FakeAsync async, {
    required double index,
    double lonOffset = 0,
    double accuracy = 5,
  }) {
    location.fixes.add(
      GeoFix(
        t: async.elapsed.inMilliseconds,
        latitude: 27 + index * TestRoutes.stepDegrees,
        longitude: 85 + lonOffset,
        accuracyM: accuracy,
      ),
    );
    async.flushMicrotasks();
  }

  void run(void Function(FakeAsync async, LocationNavigationGuidance g) body) =>
      fakeAsync((async) {
        final g = guidance(async);
        body(async, g);
        unawaited(g.stop());
        async.flushMicrotasks();
      });

  tearDown(() => location.close());

  setUp(() {
    location = _Location();
    repository = _Repository();
    display = _Display();
  });

  test('starting shows the first turn and waits for a position', () {
    run((async, g) {
      unawaited(g.start(params: params()));
      async.flushMicrotasks();
      expect(g.current.status, GuidanceStatus.acquiring);
      expect(g.current.destination, destination);
      expect(display.steps.single.maneuver, Maneuver.left);
      expect(location.opens, 1);
    });
  });

  test('fixes on the route keep guiding and send each new step', () {
    run((async, g) {
      unawaited(g.start(params: params()));
      async.flushMicrotasks();
      fix(async, index: 1);
      expect(g.current.status, GuidanceStatus.guiding);
      expect(g.current.position, isNotNull);
      expect(g.current.step?.distanceToTurnM, closeTo(4 * TestRoutes.stepM, 1));
      final sent = display.steps.length;
      fix(async, index: 1);
      expect(display.steps, hasLength(sent));
      fix(async, index: 4.5);
      expect(display.steps.length, greaterThan(sent));
      expect(display.steps.last.maneuver, Maneuver.left);
    });
  });

  test('after the turn the destination is announced', () {
    run((async, g) {
      unawaited(g.start(params: params()));
      async.flushMicrotasks();
      fix(async, index: 7);
      expect(g.current.step?.maneuver, Maneuver.destination);
      expect(display.steps.last.maneuver, Maneuver.destination);
    });
  });

  test('a fix with a bad accuracy is ignored', () {
    run((async, g) {
      unawaited(g.start(params: params()));
      async.flushMicrotasks();
      fix(async, index: 3, accuracy: 300);
      expect(g.current.status, GuidanceStatus.acquiring);
      expect(g.current.position, isNull);
    });
  });

  group('off route', () {
    void drift(FakeAsync async, {required int fixes, int everyMs = 2000}) {
      for (var i = 0; i < fixes; i++) {
        async.elapse(Duration(milliseconds: everyMs));
        fix(async, index: 3, lonOffset: 0.0008);
      }
    }

    test('a short detour does not reroute', () {
      run((async, g) {
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        drift(async, fixes: 2);
        fix(async, index: 3);
        drift(async, fixes: 2);
        expect(repository.requests, isEmpty);
        expect(g.current.status, GuidanceStatus.guiding);
      });
    });

    test('a sustained detour reroutes once from where you are', () {
      run((async, g) {
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        drift(async, fixes: 4);
        expect(repository.requests, hasLength(1));
        expect(repository.requests.single.to, destination.point);
        expect(
          repository.requests.single.from.longitude,
          closeTo(85.0008, 1e-9),
        );
        expect(g.current.status, GuidanceStatus.guiding);
      });
    });

    test('the status shows rerouting while the request is out', () {
      run((async, g) {
        final reply = Completer<Either<Failure, NavRoute>>();
        final slow = _SlowRepository(reply);
        final other = LocationNavigationGuidance(
          location: location,
          repository: slow,
          display: display,
          clock: () =>
              DateTime.fromMillisecondsSinceEpoch(0).add(async.elapsed),
        );
        unawaited(other.start(params: params()));
        async.flushMicrotasks();
        drift(async, fixes: 4);
        expect(other.current.status, GuidanceStatus.rerouting);
        reply.complete(Right(TestRoutes.meridian()));
        async.flushMicrotasks();
        expect(other.current.status, GuidanceStatus.guiding);
        unawaited(other.stop());
        async.flushMicrotasks();
      });
    });

    test('no data keeps the last route and retries with a growing wait', () {
      run((async, g) {
        repository.answer = const Left(Failure.unknown());
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        drift(async, fixes: 4);
        expect(repository.requests, hasLength(1));
        expect(g.current.status, GuidanceStatus.noData);
        expect(g.current.route, isNotNull);
        drift(async, fixes: 10);
        expect(repository.requests, hasLength(1));
        drift(async, fixes: 5);
        expect(repository.requests, hasLength(2));
        drift(async, fixes: 20);
        expect(repository.requests, hasLength(2));
        drift(async, fixes: 10);
        expect(repository.requests, hasLength(3));
        expect(g.current.status, GuidanceStatus.noData);
      });
    });

    test('returning to the road after no data resumes guiding', () {
      run((async, g) {
        repository.answer = const Left(Failure.unknown());
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        drift(async, fixes: 4);
        expect(g.current.status, GuidanceStatus.noData);
        fix(async, index: 3);
        expect(g.current.status, GuidanceStatus.guiding);
      });
    });
  });

  group('arrival', () {
    test('arriving shows the destination and clears the display later', () {
      run((async, g) {
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        fix(async, index: 9.95);
        expect(g.current.status, GuidanceStatus.arrived);
        expect(display.steps.last.maneuver, Maneuver.destination);
        expect(display.steps.last.distanceToTurnM, 0);
        expect(display.ended, 0);
        async.elapse(LocationNavigationGuidance.clearAfterArrival);
        expect(display.ended, 1);
      });
    });

    test('later fixes after arriving change nothing', () {
      run((async, g) {
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        fix(async, index: 9.95);
        fix(async, index: 3);
        expect(g.current.status, GuidanceStatus.arrived);
      });
    });
  });

  group('no GPS', () {
    test('silence for ten seconds shows GPS lost, a fix recovers it', () {
      run((async, g) {
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        fix(async, index: 1);
        async.elapse(const Duration(seconds: 13));
        expect(g.current.status, GuidanceStatus.gpsLost);
        expect(g.current.step, isNotNull);
        fix(async, index: 1.2);
        expect(g.current.status, GuidanceStatus.guiding);
      });
    });

    test('a failed stream shows GPS lost and is reopened', () {
      run((async, g) {
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        location.fixes.addError(StateError('off'));
        async.flushMicrotasks();
        expect(g.current.status, GuidanceStatus.gpsLost);
        expect(location.opens, 1);
        async.elapse(LocationNavigationGuidance.reopenAfter);
        expect(location.opens, 2);
      });
    });

    test('a lifecycle signal reopens the stream', () {
      run((async, g) {
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        location.reopen.add(null);
        async.flushMicrotasks();
        expect(location.opens, 2);
      });
    });
  });

  group('stopping', () {
    test('stop clears the display and returns to idle', () {
      fakeAsync((async) {
        final g = guidance(async);
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        fix(async, index: 2);
        unawaited(g.stop());
        async.flushMicrotasks();
        expect(g.current.status, GuidanceStatus.idle);
        expect(g.current.route, isNull);
        expect(display.ended, 1);
        fix(async, index: 3);
        expect(g.current.status, GuidanceStatus.idle);
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('a new start replaces the running one', () {
      run((async, g) {
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        unawaited(g.start(params: params()));
        async.flushMicrotasks();
        expect(g.current.status, GuidanceStatus.acquiring);
        expect(location.opens, 2);
      });
    });

    test(
      'stale reroute finishing after restart does not clear active reroute',
      () {
        run((async, g) {
          final firstReply = Completer<Either<Failure, NavRoute>>();
          final secondReply = Completer<Either<Failure, NavRoute>>();
          final repo = _QueuedRepository([firstReply, secondReply]);
          final other = LocationNavigationGuidance(
            location: location,
            repository: repo,
            display: display,
            clock: () =>
                DateTime.fromMillisecondsSinceEpoch(0).add(async.elapsed),
          );
          void drift() {
            for (var i = 0; i < 4; i++) {
              async.elapse(const Duration(seconds: 2));
              fix(async, index: 3, lonOffset: 0.0008);
            }
          }

          unawaited(other.start(params: params()));
          async.flushMicrotasks();
          drift();
          expect(repo.requests, hasLength(1));

          unawaited(other.start(params: params()));
          async.flushMicrotasks();
          drift();
          expect(repo.requests, hasLength(2));
          expect(other.current.status, GuidanceStatus.rerouting);

          firstReply.complete(Right(TestRoutes.meridian()));
          async.flushMicrotasks();
          expect(other.current.status, GuidanceStatus.rerouting);

          drift();
          expect(repo.requests, hasLength(2));

          secondReply.complete(Right(TestRoutes.meridian()));
          async.flushMicrotasks();
          expect(other.current.status, GuidanceStatus.guiding);
          unawaited(other.stop());
          async.flushMicrotasks();
        });
      },
    );
  });

  test('a failed guide send is retried on the next fix with the same step', () {
    run((async, g) {
      final flaky = _FlakyDisplay()..failNext = true;
      final other = LocationNavigationGuidance(
        location: location,
        repository: repository,
        display: flaky,
        clock: () => DateTime.fromMillisecondsSinceEpoch(0).add(async.elapsed),
      );
      unawaited(other.start(params: params()));
      async.flushMicrotasks();
      expect(flaky.steps, isEmpty);

      flaky.failNext = false;
      fix(async, index: 0);
      expect(flaky.steps, hasLength(1));
      unawaited(other.stop());
      async.flushMicrotasks();
    });
  });
}

class _SlowRepository extends _Repository {
  _SlowRepository(this.reply);

  final Completer<Either<Failure, NavRoute>> reply;

  @override
  ResultFuture<NavRoute> planRoute({required PlanRouteParams params}) {
    requests.add(params);
    return reply.future;
  }
}

class _QueuedRepository extends _Repository {
  _QueuedRepository(this.replies);

  final List<Completer<Either<Failure, NavRoute>>> replies;
  var _index = 0;

  @override
  ResultFuture<NavRoute> planRoute({required PlanRouteParams params}) {
    requests.add(params);
    return replies[_index++].future;
  }
}

class _FlakyDisplay extends _Display {
  bool failNext = false;

  @override
  Future<void> guide({required NavStep step}) async {
    if (failNext) {
      throw StateError('ble');
    }
    await super.guide(step: step);
  }
}
