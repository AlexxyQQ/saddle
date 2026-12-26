import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/error/typedef.dart';
import 'package:saddle/core/services/vehicle/data/helpers/navigation_frames.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_call_activity.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_navigation_activity.dart';
import 'package:saddle/core/services/vehicle/domain/entities/nav_step.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_call_state.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_display_settings_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_ready_task.dart';
import 'package:saddle/features/ride_assist/data/services/vehicle_navigation_session.dart';
import 'package:saddle/features/ride_assist/domain/entities/ride_notice.dart';
import 'package:saddle/features/ride_assist/domain/repositories/ride_assist_repository.dart';

class _Link implements IVehicleLink {
  final tasks = <IVehicleReadyTask>[];
  final writes = <List<List<int>>>[];
  int displayTexts = 0;
  VehicleModel model = VehicleModel.ntorqU812;
  VehicleLinkStatus linkStatus = VehicleLinkStatus.connected;
  VehicleTelemetry telemetryNow = const VehicleTelemetry();

  @override
  VehicleLinkStatus get currentStatus => linkStatus;

  @override
  Stream<VehicleLinkStatus> get status => const Stream.empty();

  @override
  VehicleTelemetry get currentTelemetry => telemetryNow;

  @override
  Stream<VehicleTelemetry> get telemetry => const Stream.empty();

  @override
  String? get currentAddress => null;

  @override
  Stream<List<int>> get inboundFrames => const Stream.empty();

  @override
  VehicleModel get currentModel => model;

  @override
  Stream<VehicleModel> get models => const Stream.empty();

  @override
  Stream<VehicleModel> get ready => const Stream.empty();

  @override
  void addReadyTask({required IVehicleReadyTask task}) => tasks.add(task);

  @override
  Future<void> connect({required PairedVehicle vehicle}) async {}

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> redialNow() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> send({required List<int> frame}) async => writes.add([frame]);

  @override
  Future<void> sendAll({
    required List<List<int>> frames,
    Duration gap = Duration.zero,
  }) async => writes.add(frames);

  @override
  Future<void> sendStatus({
    int times = 1,
    Duration gap = Duration.zero,
  }) async {}

  @override
  Future<void> reloadVehicle() async {}

  @override
  Future<void> sendDisplayText() async => displayTexts++;

  @override
  Future<void> sendHeldText({
    required List<int> frame,
    required Duration hold,
  }) => send(frame: frame);

  @override
  Future<bool> startFindMe() async => false;

  @override
  void pauseCycle({required Duration maxPause}) {}

  @override
  void resumeCycle() {}
}

class _Repository implements IRideAssistRepository {
  final notices$ = StreamController<RideNotice>.broadcast(sync: true);

  @override
  Stream<RideNotice> notices() => notices$.stream;

  @override
  ResultFuture<void> acceptCall() async => const Right(null);

  @override
  ResultFuture<void> endCall() async => const Right(null);

  @override
  ResultFuture<String?> lastCallNumber({required Duration within}) async =>
      const Right(null);

  @override
  ResultFuture<void> sendSms({
    required String number,
    required String text,
  }) async => const Right(null);

  Future<void> close() => notices$.close();
}

class _Settings implements IVehicleDisplaySettingsStore {
  VehicleDisplaySettings value = const VehicleDisplaySettings();

  @override
  VehicleDisplaySettings read() => value;

  @override
  Future<void> save({required VehicleDisplaySettings settings}) async =>
      value = settings;
}

void main() {
  const left = NavStep(
    distanceToTurnM: 300,
    etaSeconds: 600,
    distanceLeftM: 4500,
    maneuver: Maneuver.left,
    instruction: 'MG Road',
  );
  const right = NavStep(
    distanceToTurnM: 200,
    etaSeconds: 500,
    distanceLeftM: 4300,
    maneuver: Maneuver.right,
    instruction: 'Ring Rd',
  );

  late _Link link;
  late _Repository repository;
  late _Settings settings;
  late InMemoryNavigationActivity navigation;
  late InMemoryCallActivity calls;

  VehicleNavigationSession session(FakeAsync async) => VehicleNavigationSession(
    link: link,
    repository: repository,
    settings: settings,
    navigation: navigation,
    calls: calls,
    clock: () => DateTime(2026).add(async.elapsed),
  )..start();

  void notify(FakeAsync async, RideNotice notice) {
    repository.notices$.add(notice);
    async.flushMicrotasks();
  }

  List<List<int>> framesOf(NavStep step) =>
      NavigationFrames.encode(model: link.model, step: step);

  setUp(() {
    link = _Link();
    repository = _Repository();
    settings = _Settings();
    navigation = InMemoryNavigationActivity();
    calls = InMemoryCallActivity();
  });

  tearDown(() => repository.close());

  test('a step is sent and published', () {
    fakeAsync((async) {
      final nav = session(async);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      expect(link.writes, [framesOf(left)]);
      expect(nav.current, left);
      expect(navigation.active, isTrue);
      expect(link.tasks, [nav]);
    });
  });

  test('the step is resent every 2 s while navigating', () {
    fakeAsync((async) {
      session(async);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      async.elapse(const Duration(milliseconds: 1900));
      expect(link.writes, hasLength(1));
      async.elapse(const Duration(milliseconds: 100));
      expect(link.writes, hasLength(2));
      async.elapse(const Duration(seconds: 2));
      expect(link.writes, hasLength(3));
      expect(link.writes, everyElement(framesOf(left)));
    });
  });

  test('a new step resets the resend clock', () {
    fakeAsync((async) {
      session(async);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      async.elapse(const Duration(seconds: 1));
      notify(async, const RideNotice.navigation(key: 'k', step: right));
      expect(link.writes.last, framesOf(right));
      async.elapse(const Duration(milliseconds: 1500));
      expect(link.writes, hasLength(2));
      async.elapse(const Duration(milliseconds: 500));
      expect(link.writes, hasLength(3));
      expect(link.writes.last, framesOf(right));
    });
  });

  test('SmartXonnect throttles repeats and resends every 2.2 s', () {
    fakeAsync((async) {
      link.model = VehicleModel.ntorqSmartXonnect;
      session(async);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      notify(
        async,
        RideNotice.navigation(
          key: 'k',
          step: left.copyWith(distanceToTurnM: 310, etaSeconds: 590),
        ),
      );
      expect(link.writes, hasLength(1));
      notify(async, const RideNotice.navigation(key: 'k', step: right));
      expect(link.writes, hasLength(2));
      async.elapse(const Duration(milliseconds: 2100));
      expect(link.writes, hasLength(2));
      async.elapse(const Duration(milliseconds: 100));
      expect(link.writes, hasLength(3));
    });
  });

  test('turns are held for the whole call and resent after', () {
    fakeAsync((async) {
      session(async);
      calls.update(state: VehicleCallState.ringing);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      async.elapse(const Duration(seconds: 5));
      expect(link.writes, isEmpty);
      calls.update(state: VehicleCallState.accepted);
      async.elapse(const Duration(seconds: 5));
      expect(link.writes, isEmpty);
      calls.update(state: VehicleCallState.ended);
      async.flushMicrotasks();
      expect(link.writes, [framesOf(left)]);
    });
  });

  test('dismissing the call screen brings the turn back', () {
    fakeAsync((async) {
      session(async);
      calls.update(state: VehicleCallState.accepted);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      expect(link.writes, isEmpty);
      calls.dismiss();
      async.flushMicrotasks();
      expect(link.writes, [framesOf(left)]);
    });
  });

  test('nothing is sent with turns off or while disconnected', () {
    fakeAsync((async) {
      settings.value = const VehicleDisplaySettings(showTurns: false);
      final nav = session(async);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      async.elapse(const Duration(seconds: 5));
      expect(link.writes, isEmpty);
      expect(navigation.active, isFalse);
      expect(nav.current, left);

      settings.value = const VehicleDisplaySettings();
      link.linkStatus = VehicleLinkStatus.disconnected;
      notify(async, const RideNotice.navigation(key: 'k', step: right));
      async.elapse(const Duration(seconds: 5));
      expect(link.writes, isEmpty);
      expect(navigation.active, isTrue);
    });
  });

  test('ending sends the stopped step and restores the display', () {
    fakeAsync((async) {
      final nav = session(async);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      notify(async, const RideNotice.navigationEnded());
      expect(link.writes.last, framesOf(left.copyWith(stopped: true)));
      expect(link.displayTexts, 1);
      expect(nav.current, isNull);
      expect(navigation.active, isFalse);
      async.elapse(const Duration(seconds: 10));
      expect(link.writes, hasLength(2));
    });
  });

  test('the cluster model code picks the Raider LCD arrows', () {
    fakeAsync((async) {
      link
        ..model = VehicleModel.raider
        ..telemetryNow = const VehicleTelemetry(
          vehicleModelCode: VehicleModel.lcdClusterModelCode,
        );
      session(async);
      notify(async, const RideNotice.navigation(key: 'k', step: right));
      expect(
        link.writes.single,
        NavigationFrames.encode(
          model: VehicleModel.raider,
          step: right,
          vehicleModelCode: VehicleModel.lcdClusterModelCode,
        ),
      );
      expect(
        link.writes.single,
        isNot(NavigationFrames.encode(model: VehicleModel.raider, step: right)),
      );
    });
  });

  test('stopping an Apache route sends the cancel frame exactly once', () {
    fakeAsync((async) {
      link.model = VehicleModel.apacheRr310;
      session(async);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      notify(async, const RideNotice.navigationEnded());
      notify(async, const RideNotice.navigationEnded());
      async.elapse(const Duration(seconds: 10));
      final cancel = NavigationFrames.encode(
        model: VehicleModel.apacheRr310,
        step: left.copyWith(stopped: true),
      );
      expect(
        link.writes.where(
          (frames) =>
              frames.length == cancel.length &&
              listEquals(frames.single, cancel.single),
        ),
        hasLength(1),
      );
      expect(link.writes.last, cancel);
    });
  });

  test('only the route notification ends the route', () {
    fakeAsync((async) {
      final nav = session(async);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      notify(async, const RideNotice.navigationRemoved(key: 'other'));
      expect(nav.current, left);
      notify(async, const RideNotice.navigationRemoved(key: 'k'));
      expect(nav.current, isNull);
      expect(link.displayTexts, 1);
    });
  });

  test('reconnecting resends the current step', () {
    fakeAsync((async) {
      final nav = session(async);
      unawaited(nav.onReady(link: link, model: link.model));
      async.flushMicrotasks();
      expect(link.writes, isEmpty);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      unawaited(nav.onReady(link: link, model: link.model));
      async.flushMicrotasks();
      expect(link.writes, [framesOf(left), framesOf(left)]);
    });
  });

  test('watch seeds the current step and follows changes', () {
    fakeAsync((async) {
      final nav = session(async);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      final seen = <NavStep?>[];
      final sub = nav.watch().listen(seen.add);
      async.flushMicrotasks();
      notify(async, const RideNotice.navigation(key: 'k', step: right));
      notify(async, const RideNotice.navigationEnded());
      expect(seen, [left, right, null]);
      unawaited(sub.cancel());
    });
  });

  test('notice errors reach watchers as failures', () {
    fakeAsync((async) {
      final nav = session(async);
      Object? error;
      final sub = nav.watch().listen(null, onError: (Object e) => error = e);
      async.flushMicrotasks();
      repository.notices$.addError(const PermissionException());
      async.flushMicrotasks();
      expect(error, isA<Failure>());
      expect((error! as Failure).type, FailureType.permission);
      unawaited(sub.cancel());
    });
  });

  test('stop cancels the keep-alive and further notices', () {
    fakeAsync((async) {
      final nav = session(async);
      notify(async, const RideNotice.navigation(key: 'k', step: left));
      unawaited(nav.stop());
      async.flushMicrotasks();
      notify(async, const RideNotice.navigation(key: 'k', step: right));
      async.elapse(const Duration(seconds: 10));
      expect(link.writes, [framesOf(left)]);
    });
  });
  group('in-app guidance', () {
    test('wins over Google Maps turns while it runs', () {
      fakeAsync((async) {
        final nav = session(async);
        notify(async, const RideNotice.navigation(key: 'maps', step: left));
        expect(nav.current, left);
        unawaited(nav.guide(step: right));
        async.flushMicrotasks();
        expect(nav.current, right);
        expect(link.writes.last, framesOf(right));
        final sent = link.writes.length;
        notify(async, const RideNotice.navigation(key: 'maps', step: left));
        notify(async, const RideNotice.navigationRemoved(key: 'maps'));
        notify(async, const RideNotice.navigationEnded());
        expect(nav.current, right);
        expect(link.writes, hasLength(sent));
        expect(navigation.active, isTrue);
      });
    });

    test('ending it clears the display like a Maps stop', () {
      fakeAsync((async) {
        final nav = session(async);
        unawaited(nav.guide(step: left));
        async.flushMicrotasks();
        unawaited(nav.endGuidance());
        async.flushMicrotasks();
        expect(nav.current, isNull);
        expect(navigation.active, isFalse);
        expect(link.writes.last, framesOf(left.copyWith(stopped: true)));
        expect(link.displayTexts, 1);
      });
    });

    test('Google Maps turns are mirrored again after it ends', () {
      fakeAsync((async) {
        final nav = session(async);
        unawaited(nav.guide(step: left));
        async.flushMicrotasks();
        unawaited(nav.endGuidance());
        async.flushMicrotasks();
        notify(async, const RideNotice.navigation(key: 'maps', step: right));
        expect(nav.current, right);
        expect(link.writes.last, framesOf(right));
      });
    });

    test('is held during a call and resent after it', () {
      fakeAsync((async) {
        final nav = session(async);
        calls.update(state: VehicleCallState.ringing);
        unawaited(nav.guide(step: left));
        async.flushMicrotasks();
        expect(link.writes, isEmpty);
        expect(nav.current, left);
        calls.update(state: VehicleCallState.idle);
        async.elapse(const Duration(seconds: 3));
        expect(link.writes, isNotEmpty);
        expect(link.writes.last, framesOf(left));
      });
    });

    test('follows the turn-by-turn setting', () {
      fakeAsync((async) {
        settings.value = const VehicleDisplaySettings(showTurns: false);
        final nav = session(async);
        unawaited(nav.guide(step: left));
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 5));
        expect(link.writes, isEmpty);
        expect(navigation.active, isFalse);
        expect(nav.current, left);
      });
    });
  });
}
