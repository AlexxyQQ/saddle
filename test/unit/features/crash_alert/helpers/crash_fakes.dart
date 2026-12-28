// ignore_for_file: close_sinks

import 'dart:async';

import 'package:saddle/features/crash_alert/data/data_sources/local/crash_alert_local_data_source.dart';
import 'package:saddle/features/crash_alert/data/data_sources/remote/crash_alert_platform_data_source.dart';
import 'package:saddle/features/crash_alert/data/data_sources/remote/crash_position_data_source.dart';
import 'package:saddle/features/crash_alert/data/models/crash_countdown_model.dart';
import 'package:saddle/features/crash_alert/data/models/emergency_contact_model.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_impact.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_motion.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_position.dart';
import 'package:saddle/features/crash_alert/domain/enums/crash_message_mode.dart';
import 'package:saddle/features/crash_alert/domain/enums/sms_delivery_status.dart';

class FakeCrashLocal implements ICrashAlertLocalDataSource {
  bool enabled = false;
  List<EmergencyContactModel> contacts = [];
  CrashCountdownModel? countdown;

  @override
  bool readEnabled() => enabled;

  @override
  Future<void> writeEnabled({required bool enabled}) async =>
      this.enabled = enabled;

  @override
  Future<List<EmergencyContactModel>> readContacts() async => contacts;

  @override
  Future<void> writeContacts({
    required List<EmergencyContactModel> contacts,
  }) async => this.contacts = contacts;

  @override
  Future<CrashCountdownModel?> readCountdown() async => countdown;

  @override
  Future<void> writeCountdown({required CrashCountdownModel countdown}) async =>
      this.countdown = countdown;

  @override
  Future<void> clearCountdown() async => countdown = null;
}

class FakeCrashPlatform implements ICrashAlertPlatformDataSource {
  FakeCrashPlatform({this.mode = CrashMessageMode.silentSms});

  final CrashMessageMode mode;
  final impactEvents = StreamController<CrashImpact>.broadcast(sync: true);
  final motionEvents = StreamController<CrashMotion>.broadcast(sync: true);
  final okEvents = StreamController<void>.broadcast(sync: true);
  final sampling = <bool>[];
  final shown = <int>[];
  final sent = <({String number, String text})>[];
  final composed = <List<String>>[];
  int cleared = 0;
  bool okWhileAway = false;
  bool composeWorks = true;
  Map<String, SmsDeliveryStatus> smsResults = {};

  @override
  bool get supported => true;

  @override
  CrashMessageMode get messageMode => mode;

  @override
  Stream<CrashImpact> impacts() => impactEvents.stream;

  @override
  Stream<CrashMotion> motions() => motionEvents.stream;

  @override
  Stream<void> okPresses() => okEvents.stream;

  @override
  Future<bool> setSampling({required bool on}) async {
    sampling.add(on);
    return on;
  }

  @override
  Future<void> showAlert({
    required int deadlineMs,
    required String title,
    required String body,
    required String okLabel,
    required String endBody,
    required bool isTest,
  }) async => shown.add(deadlineMs);

  @override
  Future<void> clearAlert() async => cleared++;

  @override
  Future<bool> takeOkPressed() async => okWhileAway;

  @override
  Future<SmsDeliveryStatus> sendSms({
    required String number,
    required String text,
  }) async {
    sent.add((number: number, text: text));
    return smsResults[number] ?? SmsDeliveryStatus.sent;
  }

  @override
  Future<bool> composeSms({
    required List<String> numbers,
    required String text,
  }) async {
    composed.add(numbers);
    return composeWorks;
  }
}

class FakeCrashPositions implements ICrashPositionDataSource {
  final controller = StreamController<CrashPosition>.broadcast(sync: true);
  CrashPosition? last;
  Completer<CrashPosition?>? lastGate;

  @override
  Stream<CrashPosition> fixes() => controller.stream;

  @override
  Future<CrashPosition?> lastKnown() async =>
      lastGate != null ? await lastGate!.future : last;
}
