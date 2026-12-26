import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:saddle/core/error/typedef.dart';
import 'package:saddle/core/services/vehicle/data/helpers/sms_sender_frames.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_call_activity.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_message_counts_store.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_navigation_activity.dart';
import 'package:saddle/core/services/vehicle/domain/entities/message_counts.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/entities/social_counts.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_call_state.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/text_hold.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_display_settings_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_ready_task.dart';
import 'package:saddle/features/ride_assist/data/services/vehicle_message_session.dart';
import 'package:saddle/features/ride_assist/domain/entities/ride_notice.dart';
import 'package:saddle/features/ride_assist/domain/repositories/ride_assist_repository.dart';

class _Link implements IVehicleLink, ITextHold {
  final sent = <List<int>>[];
  final holds = <({List<int> frame, Duration hold})>[];
  VehicleModel model = VehicleModel.raider;
  VehicleLinkStatus linkStatus = VehicleLinkStatus.connected;
  bool isHeld = false;

  @override
  bool get held => isHeld;

  @override
  VehicleLinkStatus get currentStatus => linkStatus;

  @override
  Stream<VehicleLinkStatus> get status => const Stream.empty();

  @override
  VehicleTelemetry get currentTelemetry => const VehicleTelemetry();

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
  }) async {}

  @override
  Future<void> reloadVehicle() async {}

  @override
  Future<void> sendDisplayText() async {}

  @override
  Future<void> sendHeldText({
    required List<int> frame,
    required Duration hold,
  }) async {
    holds.add((frame: frame, hold: hold));
    sent.add(frame);
  }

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
  late _Link link;
  late _Repository repository;
  late _Settings settings;
  late InMemoryMessageCountsStore counts;
  late InMemoryCallActivity calls;
  late InMemoryNavigationActivity navigation;

  VehicleMessageSession build() => VehicleMessageSession(
    link: link,
    textHold: link,
    repository: repository,
    settings: settings,
    counts: counts,
    calls: calls,
    navigation: navigation,
  )..start();

  setUp(() {
    link = _Link();
    repository = _Repository();
    settings = _Settings();
    counts = InMemoryMessageCountsStore();
    calls = InMemoryCallActivity();
    navigation = InMemoryNavigationActivity();
  });

  tearDown(() => repository.close());

  test('updates the message counts store from notices', () {
    build();
    const expected = MessageCounts(
      social: SocialCounts(whatsappMessages: 4, whatsappChats: 2, instagram: 1),
      unreadSms: 3,
    );
    repository.notices$.add(const RideNotice.messageCounts(counts: expected));
    expect(counts.current, expected);
  });

  test('sends SMS sender via sendHeldText and repeats when enabled', () {
    fakeAsync((async) {
      settings.value = const VehicleDisplaySettings(messageCounts: true);
      build();
      repository.notices$.add(const RideNotice.smsReceived(sender: 'Mom'));
      async.flushMicrotasks();
      final frame = SmsSenderFrames.encode(
        model: VehicleModel.raider,
        sender: 'Mom',
      )!;
      expect(link.holds, hasLength(1));
      expect(link.holds.single.frame, frame);
      expect(link.holds.single.hold, VehicleMessageSession.smsHold);
      async.elapse(const Duration(seconds: 1));
      expect(link.sent, hasLength(SmsSenderFrames.repeatCount));
      expect(link.sent, everyElement(frame));
    });
  });

  test('skips SMS sender when disabled or model has no SMS sender frame', () {
    fakeAsync((async) {
      build();
      repository.notices$.add(const RideNotice.smsReceived(sender: 'Mom'));
      async.elapse(const Duration(seconds: 1));
      expect(link.sent, isEmpty);

      settings.value = const VehicleDisplaySettings(messageCounts: true);
      link.model = VehicleModel.ntorqU812;
      repository.notices$.add(const RideNotice.smsReceived(sender: 'Mom'));
      async.elapse(const Duration(seconds: 1));
      expect(link.sent, isEmpty);
    });
  });

  test(
    'respects priority: call, navigation and care flash block SMS sender',
    () {
      fakeAsync((async) {
        settings.value = const VehicleDisplaySettings(messageCounts: true);
        build();

        calls.update(state: VehicleCallState.ringing);
        repository.notices$.add(const RideNotice.smsReceived(sender: 'Mom'));
        async.elapse(const Duration(seconds: 1));
        expect(link.sent, isEmpty);
        calls.update(state: VehicleCallState.idle);

        navigation.update(active: true);
        repository.notices$.add(const RideNotice.smsReceived(sender: 'Mom'));
        async.elapse(const Duration(seconds: 1));
        expect(link.sent, isEmpty);
        navigation.update(active: false);

        link.isHeld = true;
        repository.notices$.add(const RideNotice.smsReceived(sender: 'Mom'));
        async.elapse(const Duration(seconds: 1));
        expect(link.sent, isEmpty);
        link.isHeld = false;

        repository.notices$.add(const RideNotice.smsReceived(sender: 'Mom'));
        async.flushMicrotasks();
        expect(link.sent, hasLength(1));
        calls.update(state: VehicleCallState.ringing);
        async.elapse(const Duration(seconds: 1));
        expect(link.sent, hasLength(1));
      });
    },
  );
}
