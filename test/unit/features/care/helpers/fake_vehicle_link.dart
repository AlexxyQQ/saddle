import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';

class FakeVehicleLink extends Fake implements IVehicleLink {
  final statuses = StreamController<VehicleLinkStatus>.broadcast(sync: true);
  final telemetries = StreamController<VehicleTelemetry>.broadcast(sync: true);
  final sent = <List<int>>[];
  final holds = <Duration>[];
  VehicleModel model = VehicleModel.ntorqU812;
  VehicleLinkStatus linkStatus = VehicleLinkStatus.connected;
  VehicleTelemetry lastTelemetry = const VehicleTelemetry();
  int displayTextRestores = 0;
  bool failSend = false;

  void emit(VehicleTelemetry telemetry) {
    lastTelemetry = telemetry;
    telemetries.add(telemetry);
  }

  void setStatus(VehicleLinkStatus status) {
    linkStatus = status;
    statuses.add(status);
  }

  @override
  VehicleLinkStatus get currentStatus => linkStatus;

  @override
  Stream<VehicleLinkStatus> get status => statuses.stream;

  @override
  VehicleTelemetry get currentTelemetry => lastTelemetry;

  @override
  Stream<VehicleTelemetry> get telemetry => telemetries.stream;

  @override
  VehicleModel get currentModel => model;

  @override
  Future<void> send({required List<int> frame}) async {
    if (failSend) {
      throw StateError('send failed');
    }
    sent.add(frame);
  }

  @override
  Future<void> sendDisplayText() async => displayTextRestores++;

  @override
  Future<void> sendHeldText({
    required List<int> frame,
    required Duration hold,
  }) async {
    await send(frame: frame);
    holds.add(hold);
  }
}
