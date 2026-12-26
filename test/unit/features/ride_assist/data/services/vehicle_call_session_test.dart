import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/error/typedef.dart';
import 'package:saddle/core/services/vehicle/data/helpers/call_frames.dart';
import 'package:saddle/core/services/vehicle/data/helpers/status_frames.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_call_activity.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/call_button.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_call_state.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/reject_message.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_display_settings_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_ready_task.dart';
import 'package:saddle/features/ride_assist/data/services/vehicle_call_session.dart';
import 'package:saddle/features/ride_assist/domain/entities/ride_notice.dart';
import 'package:saddle/features/ride_assist/domain/enums/caller_sharing_status.dart';
import 'package:saddle/features/ride_assist/domain/repositories/ride_assist_repository.dart';
import 'package:saddle/features/ride_assist/domain/services/caller_sharing.dart';

class _Link implements IVehicleLink {
  _Link({required this.calls});

  final InMemoryCallActivity calls;
  final telemetry$ = StreamController<VehicleTelemetry>.broadcast(sync: true);
  final sent = <List<int>>[];
  final drops = <({int times, Duration gap, VehicleCallState before})>[];
  VehicleModel model = VehicleModel.ntorqU812;
  VehicleLinkStatus linkStatus = VehicleLinkStatus.connected;

  @override
  VehicleLinkStatus get currentStatus => linkStatus;

  @override
  Stream<VehicleLinkStatus> get status => const Stream.empty();

  @override
  VehicleTelemetry get currentTelemetry => const VehicleTelemetry();

  @override
  Stream<VehicleTelemetry> get telemetry => telemetry$.stream;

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
  void addReadyTask({required IVehicleReadyTask task}) {}

  @override
  Future<void> connect({required PairedVehicle vehicle}) async {}

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> redialNow() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<void> send({required List<int> frame}) async => sent.add(frame);

  @override
  Future<void> sendAll({
    required List<List<int>> frames,
    Duration gap = Duration.zero,
  }) async => sent.addAll(frames);

  @override
  Future<void> sendStatus({
    int times = 1,
    Duration gap = Duration.zero,
  }) async => drops.add((times: times, gap: gap, before: calls.state));

  @override
  Future<void> reloadVehicle() async {}

  @override
  Future<void> sendDisplayText() async {}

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

  Future<void> close() => telemetry$.close();
}

class _Repository implements IRideAssistRepository {
  final notices$ = StreamController<RideNotice>.broadcast(sync: true);
  final actions = <String>[];
  final sms = <({String number, String text})>[];
  final numbers = <String?>[];
  Either<Failure, void> accept = const Right(null);
  Either<Failure, void> end = const Right(null);

  @override
  Stream<RideNotice> notices() => notices$.stream;

  @override
  ResultFuture<void> acceptCall() async {
    actions.add('accept');
    return accept;
  }

  @override
  ResultFuture<void> endCall() async {
    actions.add('end');
    return end;
  }

  @override
  ResultFuture<String?> lastCallNumber({required Duration within}) async {
    actions.add('lookup');
    return Right(numbers.isEmpty ? null : numbers.removeAt(0));
  }

  @override
  ResultFuture<void> sendSms({
    required String number,
    required String text,
  }) async {
    sms.add((number: number, text: text));
    return const Right(null);
  }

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

class _Sharing implements ICallerSharing {
  @override
  CallerSharingStatus current = CallerSharingStatus.off;

  @override
  Stream<CallerSharingStatus> watch() => const Stream.empty();

  @override
  void start() {}

  @override
  ResultFuture<void> setEnabled({required bool enabled}) async =>
      const Right(null);

  @override
  Future<void> dispose() async {}
}

void main() {
  late InMemoryCallActivity calls;
  late _Link link;
  late _Repository repository;
  late _Settings settings;
  late _Sharing sharing;

  final momFrame = CallFrames.caller(nameOrNumber: 'Mom');

  VehicleCallSession session() => VehicleCallSession(
    link: link,
    repository: repository,
    settings: settings,
    calls: calls,
    sharing: sharing,
  )..start();

  void notify(FakeAsync async, RideNotice notice) {
    repository.notices$.add(notice);
    async.flushMicrotasks();
  }

  void press(FakeAsync async, CallButton? button) {
    link.telemetry$.add(VehicleTelemetry(switchStatus: button?.code ?? 0));
    async.flushMicrotasks();
  }

  setUp(() {
    calls = InMemoryCallActivity();
    link = _Link(calls: calls);
    repository = _Repository();
    settings = _Settings();
    sharing = _Sharing();
  });

  tearDown(() async {
    await link.close();
    await repository.close();
  });

  group('the phone shares its notifications with the scooter', () {
    const ringing = RideNotice.phoneRinging();
    final unknown = CallFrames.caller(nameOrNumber: CallFrames.unknownCaller);

    test('an unnamed call is left for the scooter to name', () {
      fakeAsync((async) {
        sharing.current = CallerSharingStatus.active;
        session();
        notify(async, ringing);
        async.elapse(const Duration(seconds: 3));
        expect(link.sent, isEmpty);
        expect(calls.onScreen, isTrue);
        notify(async, const RideNotice.phoneOffhook());
        async.elapse(const Duration(seconds: 3));
        expect(link.sent, isEmpty);
        expect(calls.state, VehicleCallState.accepted);
        notify(async, const RideNotice.phoneIdle());
        expect(calls.state, VehicleCallState.ended);
        async.elapse(const Duration(seconds: 10));
      });
    });

    test('an outgoing call keeps its label', () {
      fakeAsync((async) {
        sharing.current = CallerSharingStatus.active;
        session();
        notify(async, const RideNotice.phoneOffhook(outgoing: true));
        expect(link.sent, [
          CallFrames.caller(nameOrNumber: CallFrames.outgoingCall),
        ]);
        notify(async, const RideNotice.phoneIdle());
        async.elapse(const Duration(seconds: 10));
      });
    });

    test('Unknown returns when access is missing or withdrawn', () {
      fakeAsync((async) {
        sharing.current = CallerSharingStatus.needsAccess;
        session();
        notify(async, ringing);
        expect(link.sent, [unknown]);
        sharing.current = CallerSharingStatus.active;
        async.elapse(const Duration(seconds: 2));
        expect(link.sent, hasLength(1));
        sharing.current = CallerSharingStatus.needsAccess;
        async.elapse(CallFrames.repeat);
        expect(link.sent, hasLength(2));
        notify(async, const RideNotice.phoneIdle());
        async.elapse(const Duration(seconds: 10));
      });
    });
  });

  group('ringing', () {
    test('the caller frame repeats every 500 ms for at most 60 s', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        expect(calls.state, VehicleCallState.ringing);
        expect(link.sent, [momFrame]);
        expect(call.caller, 'Mom');
        async.elapse(const Duration(seconds: 2));
        expect(link.sent, hasLength(5));
        async.elapse(const Duration(seconds: 60));
        expect(call.ringing, isFalse);
        final count = link.sent.length;
        expect(count, 1 + CallFrames.maxRinging.inMilliseconds ~/ 500);
        async.elapse(const Duration(seconds: 5));
        expect(link.sent, hasLength(count));
      });
    });

    test('a repeated notice keeps one ringing loop', () {
      fakeAsync((async) {
        session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        async.elapse(const Duration(seconds: 1));
        expect(link.sent, hasLength(3));
      });
    });

    test('caller ID off shows nothing', () {
      fakeAsync((async) {
        settings.value = const VehicleDisplaySettings(showCaller: false);
        session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        async.elapse(const Duration(seconds: 2));
        expect(link.sent, isEmpty);
        expect(calls.state, VehicleCallState.idle);
      });
    });

    test('frames are skipped while disconnected', () {
      fakeAsync((async) {
        link.linkStatus = VehicleLinkStatus.disconnected;
        session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        async.elapse(const Duration(seconds: 2));
        expect(link.sent, isEmpty);
        expect(calls.state, VehicleCallState.ringing);
      });
    });

    test('the phone state rings when no call notification arrives', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.phoneRinging(number: '+919876543210'));
        expect(call.caller, '9876543210');
        expect(link.sent.single, CallFrames.caller(nameOrNumber: '9876543210'));
        notify(async, const RideNotice.phoneRinging());
        expect(call.caller, '9876543210');
      });
    });

    test('an unknown number shows the fallback', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.phoneRinging(number: ' '));
        expect(call.caller, CallFrames.unknownCaller);
      });
    });
  });

  group('caller label', () {
    test('the contact name the platform resolved is shown', () {
      fakeAsync((async) {
        final call = session();
        notify(
          async,
          const RideNotice.phoneRinging(number: '+919876543210', name: 'Mom'),
        );
        expect(call.caller, 'Mom');
        expect(link.sent.single, momFrame);
      });
    });

    test('a late name replaces the number while ringing', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.phoneRinging());
        expect(call.caller, CallFrames.unknownCaller);
        notify(async, const RideNotice.phoneRinging(number: '9876543210'));
        expect(call.caller, '9876543210');
        notify(
          async,
          const RideNotice.phoneRinging(number: '9876543210', name: 'Mom'),
        );
        expect(call.caller, 'Mom');
        expect(link.sent.last, momFrame);
        async.elapse(CallFrames.repeat);
        expect(link.sent.last, momFrame);
      });
    });

    test('a number never replaces the name already shown', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        notify(async, const RideNotice.phoneRinging(number: '9876543210'));
        expect(call.caller, 'Mom');
        async.elapse(CallFrames.repeat);
        expect(link.sent.toSet(), {momFrame});
      });
    });

    test('answering keeps the name the phone state resolved', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.phoneRinging(number: '9876543210'));
        notify(
          async,
          const RideNotice.phoneOffhook(number: '9876543210', name: 'Mom'),
        );
        expect(call.caller, 'Mom');
        expect(calls.state, VehicleCallState.accepted);
      });
    });
  });

  group('outgoing', () {
    test('shows the callee until the call ends', () {
      fakeAsync((async) {
        final call = session();
        notify(
          async,
          const RideNotice.phoneOffhook(
            number: '+919876543210',
            name: 'Mom',
            outgoing: true,
          ),
        );
        expect(call.outgoing, isTrue);
        expect(call.caller, 'Mom');
        expect(calls.state, VehicleCallState.ringing);
        expect(link.sent, [momFrame]);
        async.elapse(const Duration(seconds: 2));
        expect(link.sent, hasLength(5));
        async.elapse(CallFrames.maxRinging * 2);
        expect(call.ringing, isTrue);
        expect(calls.state, VehicleCallState.ringing);
        expect(link.drops, isEmpty);
        notify(async, const RideNotice.phoneIdle());
        expect(call.caller, isNull);
        expect(call.outgoing, isFalse);
        expect(calls.state, VehicleCallState.ended);
      });
    });

    test('the number shows without a contact name', () {
      fakeAsync((async) {
        final call = session();
        notify(
          async,
          const RideNotice.phoneOffhook(
            number: '+91 98765 43210',
            outgoing: true,
          ),
        );
        expect(call.caller, '9876543210');
        expect(link.sent.single, CallFrames.caller(nameOrNumber: '9876543210'));
      });
    });

    test('a withheld number (iOS) shows the outgoing fallback', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.phoneOffhook(outgoing: true));
        expect(call.caller, CallFrames.outgoingCall);
        expect(
          link.sent.single,
          CallFrames.caller(nameOrNumber: CallFrames.outgoingCall),
        );
      });
    });

    test('the call notification names the callee', () {
      fakeAsync((async) {
        final call = session();
        notify(
          async,
          const RideNotice.phoneOffhook(number: '9876543210', outgoing: true),
        );
        notify(async, const RideNotice.callActive(caller: 'Mom'));
        expect(call.caller, 'Mom');
        expect(call.ringing, isTrue);
        expect(link.sent.last, momFrame);
        expect(link.drops, isEmpty);
      });
    });

    test('a call notification before the phone state names the callee', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.callActive(caller: 'Mom'));
        expect(link.sent, isEmpty);
        notify(
          async,
          const RideNotice.phoneOffhook(number: '9876543210', outgoing: true),
        );
        expect(call.caller, 'Mom');
      });
    });

    test('a repeated phone state keeps one loop and the best label', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.phoneOffhook(outgoing: true));
        notify(
          async,
          const RideNotice.phoneOffhook(number: '9876543210', outgoing: true),
        );
        expect(call.caller, '9876543210');
        notify(async, const RideNotice.phoneOffhook(outgoing: true));
        expect(call.caller, '9876543210');
        async.elapse(const Duration(seconds: 1));
        expect(link.sent, hasLength(4));
      });
    });

    test('caller ID off shows nothing', () {
      fakeAsync((async) {
        settings.value = const VehicleDisplaySettings(showCaller: false);
        session();
        notify(
          async,
          const RideNotice.phoneOffhook(name: 'Mom', outgoing: true),
        );
        async.elapse(CallFrames.maxRinging * 2);
        notify(async, const RideNotice.phoneIdle());
        expect(link.sent, isEmpty);
        expect(link.drops, isEmpty);
        expect(calls.state, VehicleCallState.idle);
      });
    });

    test('accept on the handlebar only leaves the call screen', () {
      fakeAsync((async) {
        final call = session();
        notify(
          async,
          const RideNotice.phoneOffhook(name: 'Mom', outgoing: true),
        );
        press(async, CallButton.accept);
        expect(repository.actions, isEmpty);
        expect(call.ringing, isFalse);
        expect(calls.state, VehicleCallState.accepted);
      });
    });

    test('reject with SMS ends the call without texting the callee', () {
      fakeAsync((async) {
        settings.value = const VehicleDisplaySettings(rejectSms: true);
        repository.numbers.add('9876543210');
        session();
        notify(
          async,
          const RideNotice.phoneOffhook(name: 'Mom', outgoing: true),
        );
        press(async, CallButton.rejectWithSms);
        async.elapse(const Duration(seconds: 2));
        expect(repository.actions, ['end']);
        expect(repository.sms, isEmpty);
        expect(calls.state, VehicleCallState.ended);
      });
    });

    test('an incoming call while dialling rings as usual', () {
      fakeAsync((async) {
        final call = session();
        notify(
          async,
          const RideNotice.phoneOffhook(name: 'Dad', outgoing: true),
        );
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        expect(call.outgoing, isFalse);
        expect(call.caller, 'Mom');
        expect(link.sent.last, momFrame);
      });
    });
  });

  group('call screen', () {
    int callerFrames(FakeAsync async, Duration over) {
      final before = link.sent.length;
      async.elapse(over);
      return link.sent.length - before;
    }

    test('stays up for the whole answered call and clears at the end', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.phoneRinging(name: 'Mom'));
        notify(async, const RideNotice.phoneOffhook());
        expect(callerFrames(async, const Duration(minutes: 5)), 300);
        expect(link.sent.last, momFrame);
        expect(calls.onScreen, isTrue);
        notify(async, const RideNotice.phoneIdle());
        expect(callerFrames(async, const Duration(seconds: 5)), 0);
        expect(call.showing, isFalse);
        expect(calls.onScreen, isFalse);
      });
    });

    test('rings past a minute while the phone says it is ringing', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        notify(async, const RideNotice.phoneRinging(name: 'Mom'));
        async.elapse(CallFrames.maxRinging * 2);
        expect(call.ringing, isTrue);
      });
    });

    test('a removed call notification does not end a live phone call', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.phoneRinging(name: 'Mom'));
        notify(async, const RideNotice.callEnded());
        async.elapse(const Duration(seconds: 5));
        expect(call.caller, 'Mom');
        expect(call.ringing, isTrue);
      });
    });

    test('a replaced call notification keeps the screen', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        notify(async, const RideNotice.callEnded());
        notify(async, const RideNotice.callActive(caller: 'Mom'));
        async.elapse(const Duration(seconds: 5));
        expect(call.caller, 'Mom');
        expect(call.showing, isTrue);
        expect(calls.state, VehicleCallState.accepted);
      });
    });

    test('a call already under way is shown', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.phoneOffhook());
        expect(call.caller, CallFrames.unknownCaller);
        expect(calls.state, VehicleCallState.accepted);
        expect(callerFrames(async, const Duration(seconds: 3)), 3);
      });
    });

    test('a second accept press keeps the answered call on screen', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        press(async, CallButton.accept);
        press(async, null);
        press(async, CallButton.accept);
        expect(call.showing, isTrue);
        expect(calls.onScreen, isTrue);
        expect(repository.actions, ['accept']);
      });
    });
  });

  group('drop', () {
    test('answering sends the status first and keeps the caller up', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        notify(async, const RideNotice.callActive(caller: 'Mom'));
        expect(call.ringing, isFalse);
        expect(calls.state, VehicleCallState.accepted);
        expect(link.drops, [
          (times: 1, gap: CallFrames.dropGap, before: VehicleCallState.ringing),
        ]);
        final count = link.sent.length;
        async.elapse(const Duration(seconds: 2));
        expect(link.sent, hasLength(count + 2));
        expect(link.sent.last, momFrame);
      });
    });

    test('SmartXonnect sends the status frame three times', () {
      fakeAsync((async) {
        link.model = VehicleModel.ntorqSmartXonnect;
        session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        notify(async, const RideNotice.callActive());
        expect(link.drops.single.times, 3);
      });
    });

    test('an ended call goes back to idle after two status periods', () {
      fakeAsync((async) {
        final call = session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        notify(async, const RideNotice.callEnded());
        async.elapse(CallFrames.removalGrace);
        expect(call.caller, isNull);
        expect(calls.state, VehicleCallState.ended);
        async.elapse(StatusFrames.interval * 2);
        expect(calls.state, VehicleCallState.idle);
      });
    });

    test('an active call without a ringing one is ignored', () {
      fakeAsync((async) {
        session();
        notify(async, const RideNotice.callActive(caller: 'Mom'));
        notify(async, const RideNotice.callEnded());
        expect(link.drops, isEmpty);
        expect(calls.state, VehicleCallState.idle);
      });
    });

    test('phone offhook and idle drive the call without notifications', () {
      fakeAsync((async) {
        session();
        notify(async, const RideNotice.phoneRinging(number: '123'));
        notify(async, const RideNotice.phoneOffhook());
        expect(calls.state, VehicleCallState.accepted);
        notify(async, const RideNotice.phoneIdle());
        expect(calls.state, VehicleCallState.ended);
        expect(link.drops, hasLength(2));
      });
    });
  });

  group('handlebar buttons', () {
    test('accept answers a ringing call once per press', () {
      fakeAsync((async) {
        session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        press(async, CallButton.accept);
        press(async, CallButton.accept);
        expect(repository.actions, ['accept']);
        expect(calls.state, VehicleCallState.accepted);
        press(async, null);
        press(async, CallButton.accept);
        expect(repository.actions, ['accept']);
      });
    });

    test('a failed accept keeps ringing', () {
      fakeAsync((async) {
        repository.accept = const Left(Failure.unknown());
        final call = session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        press(async, CallButton.accept);
        expect(call.ringing, isTrue);
        expect(calls.state, VehicleCallState.ringing);
      });
    });

    test('reject ends the call', () {
      fakeAsync((async) {
        session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        press(async, CallButton.reject);
        expect(repository.actions, ['end']);
        expect(calls.state, VehicleCallState.ended);
        expect(repository.sms, isEmpty);
      });
    });

    test('reject with SMS texts the last caller, retrying the log', () {
      fakeAsync((async) {
        settings.value = const VehicleDisplaySettings(
          rejectSms: true,
          rejectSmsText: 'On the scooter',
        );
        repository.numbers.addAll([null, null, '9876543210']);
        session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        press(async, CallButton.rejectWithSms);
        async.elapse(const Duration(seconds: 3));
        expect(repository.actions, ['end', 'lookup', 'lookup', 'lookup']);
        expect(repository.sms, [
          (number: '9876543210', text: 'On the scooter'),
        ]);
      });
    });

    test('reject with SMS gives up after five lookups', () {
      fakeAsync((async) {
        settings.value = const VehicleDisplaySettings(rejectSms: true);
        session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        press(async, CallButton.rejectWithSms);
        async.elapse(const Duration(seconds: 10));
        expect(
          repository.actions.where((action) => action == 'lookup'),
          hasLength(VehicleCallSession.smsAttempts),
        );
        expect(repository.sms, isEmpty);
      });
    });

    test('reject with SMS off only ends the call', () {
      fakeAsync((async) {
        repository.numbers.add('1');
        session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        press(async, CallButton.rejectWithSms);
        async.elapse(const Duration(seconds: 2));
        expect(repository.actions, ['end']);
      });
    });

    test('the default message is used when none is set', () {
      fakeAsync((async) {
        settings.value = const VehicleDisplaySettings(rejectSms: true);
        repository.numbers.add('1');
        session();
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        press(async, CallButton.rejectWithSms);
        expect(repository.sms.single.text, RejectMessage.fallback);
      });
    });

    test('buttons do nothing when disabled or without a call', () {
      fakeAsync((async) {
        session();
        press(async, CallButton.reject);
        settings.value = const VehicleDisplaySettings(callButtons: false);
        notify(async, const RideNotice.incomingCall(caller: 'Mom'));
        press(async, CallButton.accept);
        expect(repository.actions, isEmpty);
      });
    });
  });

  test('stop ends ringing and ignores later notices', () {
    fakeAsync((async) {
      final call = session();
      notify(async, const RideNotice.incomingCall(caller: 'Mom'));
      unawaited(call.stop());
      async.flushMicrotasks();
      final count = link.sent.length;
      async.elapse(const Duration(seconds: 2));
      notify(async, const RideNotice.incomingCall(caller: 'Dad'));
      expect(link.sent, hasLength(count));
    });
  });
}
