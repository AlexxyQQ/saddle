import 'entities/paired_vehicle.dart';
import 'entities/range_estimate.dart';
import 'entities/vehicle_telemetry.dart';
import 'enums/vehicle_link_status.dart';
import 'enums/vehicle_model.dart';
import 'vehicle_ready_task.dart';

abstract interface class IVehicleLink {
  VehicleLinkStatus get currentStatus;

  Stream<VehicleLinkStatus> get status;

  VehicleTelemetry get currentTelemetry;

  Stream<VehicleTelemetry> get telemetry;

  String? get currentAddress;

  Stream<List<int>> get inboundFrames;

  VehicleModel get currentModel;

  Stream<VehicleModel> get models;

  Stream<VehicleModel> get ready;

  void addReadyTask({required IVehicleReadyTask task});

  Future<void> connect({required PairedVehicle vehicle});

  Future<void> disconnect();

  Future<void> redialNow();

  Future<void> send({required List<int> frame});

  Future<void> sendAll({
    required List<List<int>> frames,
    Duration gap = Duration.zero,
  });

  Future<void> sendStatus({int times = 1, Duration gap = Duration.zero});

  Future<void> reloadVehicle();

  Future<void> sendDisplayText();

  Future<void> sendHeldText({required List<int> frame, required Duration hold});

  Future<bool> startFindMe();

  void pauseCycle({required Duration maxPause});

  void resumeCycle();

  Future<void> dispose();
}

extension VehicleLinkRange on IVehicleLink {
  RangeEstimate? get currentRangeEstimate => currentTelemetry.rangeEstimate;

  Stream<RangeEstimate?> get rangeEstimates =>
      telemetry.map((sample) => sample.rangeEstimate).distinct();
}
