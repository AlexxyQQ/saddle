import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/features/crash_alert/data/models/crash_countdown_model.dart';
import 'package:saddle/features/crash_alert/data/models/emergency_contact_model.dart';
import 'package:saddle/features/crash_alert/data/repositories/crash_alert_repository_impl.dart';
import 'package:saddle/features/crash_alert/data/services/sensor_crash_alert_service.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_alert_texts.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_impact.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_position.dart';
import 'package:saddle/features/crash_alert/domain/enums/crash_message_mode.dart';
import 'package:saddle/features/crash_alert/domain/enums/crash_phase.dart';
import 'package:saddle/features/crash_alert/domain/enums/sms_delivery_status.dart';

import '../../care/helpers/fake_vehicle_link.dart';
import '../helpers/crash_fakes.dart';

const _texts = CrashAlertTexts(
  title: 'Crash detected',
  body: 'Tap I am OK',
  okLabel: 'I am OK',
  endBody: 'Countdown ended',
  smsTemplate: 'Crash. ${CrashAlertTexts.linkToken}',
  noPositionText: 'unknown',
);

const _mum = EmergencyContactModel(id: '1', name: 'Mum', number: '9841000001');
const _sam = EmergencyContactModel(id: '2', name: 'Sam', number: '9841000002');

void main() {
  late FakeAsync async;
  late FakeVehicleLink link;
  late FakeCrashLocal local;
  late FakeCrashPlatform platform;
  late FakeCrashPositions positions;
  late SensorCrashAlertService service;
  const origin = 1000000;

  int now() => origin + async.elapsed.inMilliseconds;

  void build({CrashMessageMode mode = CrashMessageMode.silentSms}) {
    link = FakeVehicleLink();
    local = FakeCrashLocal()
      ..enabled = true
      ..contacts = [_mum, _sam];
    platform = FakeCrashPlatform(mode: mode);
    positions = FakeCrashPositions()
      ..last = const CrashPosition(
        latitude: 27.7,
        longitude: 85.3,
        atMs: origin,
      );
    service = SensorCrashAlertService(
      link: link,
      repository: CrashAlertRepositoryImpl(local: local),
      platform: platform,
      positions: positions,
      local: local,
      clock: now,
    )..publishTexts(texts: _texts);
  }

  Future<void> started() async {
    await service.start();
    async.flushMicrotasks();
  }

  void ride({required int kmh, required int seconds}) {
    for (var i = 0; i < seconds; i++) {
      link.emit(VehicleTelemetry(speedKmh: kmh));
      async.elapse(const Duration(seconds: 1));
    }
  }

  void crash() {
    ride(kmh: 40, seconds: 10);
    platform.impactEvents.add(CrashImpact(atMs: now(), peakG: 9));
    link.setStatus(VehicleLinkStatus.disconnected);
    for (var i = 0; i < 5; i++) {
      positions.controller.add(
        CrashPosition(
          latitude: 27.7,
          longitude: 85.3,
          atMs: now(),
          speedKmh: 0,
        ),
      );
      async.elapse(const Duration(seconds: 1));
    }
  }

  void run(Future<void> Function() body) {
    fakeAsync((fake) {
      async = fake;
      build();
      unawaited(body());
      async.flushMicrotasks();
    });
  }

  test('samples only while the scooter is moving', () {
    run(() async {
      link
        ..linkStatus = VehicleLinkStatus.connected
        ..lastTelemetry = const VehicleTelemetry(speedKmh: 0)
        ..emit(const VehicleTelemetry(speedKmh: 0));
      await started();
      async.elapse(const Duration(seconds: 3));
      expect(platform.sampling, isEmpty);

      ride(kmh: 30, seconds: 2);
      expect(platform.sampling, [true]);

      ride(kmh: 0, seconds: 40);
      expect(platform.sampling, [true, false]);
    });
  });

  test('never samples while crash alert is off', () {
    run(() async {
      local.enabled = false;
      await started();

      ride(kmh: 30, seconds: 5);

      expect(platform.sampling, isEmpty);
    });
  });

  test('a crash starts a 60 second countdown and shows the alert', () {
    run(() async {
      await started();
      crash();

      expect(service.current.phase, CrashPhase.counting);
      expect(service.current.isTest, isFalse);
      expect(platform.shown, hasLength(1));
      expect(local.countdown, isNotNull);
      expect(platform.sent, isEmpty);
    });
  });

  test('publishing unchanged text during a countdown does not re-alert', () {
    run(() async {
      await started();
      crash();

      service.publishTexts(texts: _texts);
      async.flushMicrotasks();
      expect(platform.shown, hasLength(1));

      service.publishTexts(texts: _texts.copyWith(title: 'Updated'));
      async.flushMicrotasks();
      expect(platform.shown, hasLength(2));
    });
  });

  test('pressing I am OK cancels the countdown and sends nothing', () {
    run(() async {
      await started();
      crash();
      await service.confirmOk();
      async.elapse(const Duration(seconds: 90));

      expect(service.current.phase, CrashPhase.idle);
      expect(platform.sent, isEmpty);
      expect(local.countdown, isNull);
      expect(platform.cleared, greaterThan(0));
    });
  });

  test('I am OK from the notification cancels as well', () {
    run(() async {
      await started();
      crash();
      platform.okEvents.add(null);
      async.flushMicrotasks();

      expect(service.current.phase, CrashPhase.idle);
    });
  });

  test('when the countdown runs out each contact is texted the position', () {
    run(() async {
      await started();
      platform.smsResults = {_sam.number: SmsDeliveryStatus.noService};
      crash();
      async.elapse(const Duration(seconds: 61));

      expect(service.current.phase, CrashPhase.finished);
      expect(platform.sent.map((s) => s.number), [_mum.number, _sam.number]);
      expect(platform.sent.first.text, contains('maps.google.com/?q=27.70000'));
      expect(platform.sent.first.text, contains('openstreetmap.org'));
      expect(service.current.deliveries.map((d) => d.status), [
        SmsDeliveryStatus.sent,
        SmsDeliveryStatus.noService,
      ]);
      expect(service.current.hasFailures, isTrue);
      expect(local.countdown, isNull);
    });
  });

  test('a test runs the countdown and messages nobody', () {
    run(() async {
      await started();
      await service.startTest();

      expect(service.current.isTest, isTrue);
      expect(service.current.phase, CrashPhase.counting);

      async.elapse(const Duration(seconds: 61));

      expect(service.current.phase, CrashPhase.finished);
      expect(service.current.isTest, isTrue);
      expect(platform.sent, isEmpty);
      expect(platform.composed, isEmpty);
    });
  });

  test('dismiss returns to idle once finished', () {
    run(() async {
      await started();
      await service.startTest();
      async.elapse(const Duration(seconds: 61));
      await service.dismiss();

      expect(service.current.phase, CrashPhase.idle);
    });
  });

  test('a countdown still running at relaunch is picked up', () {
    run(() async {
      local.countdown = CrashCountdownModel(
        startedAtMs: now() - 20000,
        deadlineMs: now() + 40000,
      );
      await started();

      expect(service.current.phase, CrashPhase.counting);
      expect(service.current.countdown?.remainingSeconds(nowMs: now()), 40);
      expect(platform.shown, hasLength(1));

      async.elapse(const Duration(seconds: 41));
      expect(service.current.phase, CrashPhase.finished);
      expect(platform.sent, hasLength(2));
    });
  });

  test('a countdown that ran out while the app was away is sent now', () {
    run(() async {
      local.countdown = CrashCountdownModel(
        startedAtMs: now() - 90000,
        deadlineMs: now() - 30000,
      );
      await started();

      expect(service.current.phase, CrashPhase.finished);
      expect(platform.sent, hasLength(2));
    });
  });

  test('I am OK pressed while the app was away cancels at relaunch', () {
    run(() async {
      local.countdown = CrashCountdownModel(
        startedAtMs: now() - 20000,
        deadlineMs: now() + 40000,
      );
      platform.okWhileAway = true;
      await started();

      expect(service.current.phase, CrashPhase.idle);
      expect(local.countdown, isNull);
    });
  });

  test('without contacts nothing is sent and the report says so', () {
    run(() async {
      local.contacts = [];
      await started();
      crash();
      async.elapse(const Duration(seconds: 61));

      expect(service.current.phase, CrashPhase.finished);
      expect(service.current.deliveries, isEmpty);
      expect(platform.sent, isEmpty);
    });
  });

  group('iOS', () {
    void runIos(Future<void> Function() body) {
      fakeAsync((fake) {
        async = fake;
        build(mode: CrashMessageMode.composeSms);
        unawaited(body());
        async.flushMicrotasks();
      });
    }

    test('hands over a prepared message instead of sending', () {
      runIos(() async {
        await started();
        crash();
        async.elapse(const Duration(seconds: 61));

        expect(service.current.phase, CrashPhase.finished);
        expect(platform.sent, isEmpty);
        expect(platform.composed.single, [_mum.number, _sam.number]);
        expect(service.current.smsBody, contains('maps.google.com'));
        expect(service.current.composerFailed, isFalse);
      });
    });

    test('flags it when the message window could not open', () {
      runIos(() async {
        platform.composeWorks = false;
        await started();
        crash();
        async.elapse(const Duration(seconds: 61));

        expect(service.current.composerFailed, isTrue);
      });
    });
  });

  test('confirmOk during expire stops SMS from being sent', () {
    run(() async {
      final clearGate = Completer<void>();
      final racingLocal = _GatedCrashLocal(local, clearGate: clearGate);
      final racing = SensorCrashAlertService(
        link: link,
        repository: CrashAlertRepositoryImpl(local: racingLocal),
        platform: platform,
        positions: positions,
        local: racingLocal,
        clock: now,
      )..publishTexts(texts: _texts);
      await racing.start();
      async.flushMicrotasks();
      crash();
      async
        ..elapse(const Duration(seconds: 60))
        ..flushMicrotasks();
      await racing.confirmOk();
      clearGate.complete();
      async.flushMicrotasks();

      expect(racing.current.phase, CrashPhase.idle);
      expect(platform.sent, isEmpty);
      await racing.dispose();
    });
  });

  test('concurrent startTest calls enter counting once', () {
    run(() async {
      final posGate = Completer<CrashPosition?>();
      positions.lastGate = posGate;
      await started();
      final first = service.startTest();
      final second = service.startTest();
      async.flushMicrotasks();
      posGate.complete(
        const CrashPosition(latitude: 27.7, longitude: 85.3, atMs: origin),
      );
      await Future.wait([first, second]);

      expect(service.current.phase, CrashPhase.counting);
      expect(platform.shown, hasLength(1));
    });
  });

  test('expired real crash stays persisted when texts are not ready', () {
    run(() async {
      final noTextService = SensorCrashAlertService(
        link: link,
        repository: CrashAlertRepositoryImpl(local: local),
        platform: platform,
        positions: positions,
        local: local,
        clock: now,
      );
      local.countdown = CrashCountdownModel(
        startedAtMs: now() - 90000,
        deadlineMs: now() - 30000,
      );
      await noTextService.start();
      async.flushMicrotasks();

      expect(local.countdown, isNotNull);
      expect(platform.sent, isEmpty);
      await noTextService.dispose();
    });
  });

  test('disarming clears last fix before the next alert', () {
    run(() async {
      await started();
      ride(kmh: 40, seconds: 10);
      positions.controller.add(
        CrashPosition(
          latitude: 27.1,
          longitude: 85.1,
          atMs: now(),
          speedKmh: 0,
        ),
      );
      async.flushMicrotasks();
      ride(kmh: 0, seconds: 40);
      positions.last = const CrashPosition(
        latitude: 27.9,
        longitude: 85.9,
        atMs: origin,
      );
      await service.startTest();

      expect(service.current.countdown?.position?.latitude, 27.9);
    });
  });
}

class _GatedCrashLocal extends FakeCrashLocal {
  _GatedCrashLocal(FakeCrashLocal source, {required this.clearGate}) {
    enabled = source.enabled;
    contacts = List.of(source.contacts);
    countdown = source.countdown;
  }

  final Completer<void> clearGate;
  bool _gatedOnce = false;

  @override
  Future<void> clearCountdown() async {
    if (!_gatedOnce) {
      _gatedOnce = true;
      await clearGate.future;
    }
    await super.clearCountdown();
  }
}
