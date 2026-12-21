import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../../domain/entities/vehicle_display_info.dart';
import 'vehicle_display_data_source.dart';

@LazySingleton(as: IVehicleDisplayDataSource)
class LinkVehicleDisplayDataSource implements IVehicleDisplayDataSource {
  const LinkVehicleDisplayDataSource({required IVehicleLink link})
    : _link = link;

  final IVehicleLink _link;

  @override
  VehicleDisplayInfo current() => VehicleDisplayInfo(
    model: _link.currentModel,
    connected: _link.currentStatus.isConnected,
    modelCode: _link.currentTelemetry.vehicleModelCode,
    softwareVersion: _link.currentTelemetry.softwareVersion,
  );

  @override
  Stream<VehicleDisplayInfo> watch() {
    final subscriptions = <StreamSubscription<Object?>>[];
    late final StreamController<VehicleDisplayInfo> controller;
    void push(Object? _) => controller.add(current());
    controller = StreamController<VehicleDisplayInfo>(
      onListen: () {
        push(null);
        subscriptions.addAll([
          _link.status.listen(push),
          _link.models.listen(push),
          _link.telemetry.listen(push),
        ]);
      },
      onCancel: () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
        await controller.close();
      },
    );
    return controller.stream.distinct();
  }

  @override
  Future<void> reload() => _link.reloadVehicle();

  @override
  Future<void> sendText() => _link.sendDisplayText();
}
