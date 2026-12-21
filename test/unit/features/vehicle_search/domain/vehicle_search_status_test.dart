import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/features/vehicle_search/domain/entities/vehicle_search_status.dart';
import 'package:saddle/features/vehicle_search/domain/enums/vehicle_search_phase.dart';

void main() {
  const vehicle = PairedVehicle(address: 'AA', name: 'Ntorq');

  VehicleSearchStatus resolve({
    bool enabled = true,
    PairedVehicle? vehicle = vehicle,
    VehicleLinkStatus link = VehicleLinkStatus.disconnected,
    bool suspended = false,
  }) => VehicleSearchStatus.resolve(
    enabled: enabled,
    vehicle: vehicle,
    link: link,
    suspended: suspended,
  );

  test('searches for an enabled paired vehicle while disconnected', () {
    final status = resolve();

    expect(status.phase, VehicleSearchPhase.searching);
    expect(status.persistent, isTrue);
    expect(status.phase.runsService, isTrue);
    expect(status.vehicleName, 'Ntorq');
  });

  test('is off when disabled and nothing is linked', () {
    final status = resolve(enabled: false);

    expect(status.phase, VehicleSearchPhase.off);
    expect(status.persistent, isFalse);
    expect(status.phase.runsService, isFalse);
  });

  test('is idle without a paired vehicle', () {
    final status = resolve(vehicle: null);

    expect(status.phase, VehicleSearchPhase.idle);
    expect(status.persistent, isFalse);
    expect(status.vehicleName, isEmpty);
  });

  test('is paused after a deliberate disconnect', () {
    final status = resolve(suspended: true);

    expect(status.phase, VehicleSearchPhase.paused);
    expect(status.phase.runsService, isFalse);
    expect(status.persistent, isTrue);
  });

  test('follows the link while it connects or is connected', () {
    expect(
      resolve(link: VehicleLinkStatus.connecting).phase,
      VehicleSearchPhase.searching,
    );
    expect(
      resolve(link: VehicleLinkStatus.connected, suspended: true).phase,
      VehicleSearchPhase.connected,
    );
  });

  test('keeps an in-app session in the service even when search is off', () {
    final status = resolve(enabled: false, link: VehicleLinkStatus.connected);

    expect(status.phase, VehicleSearchPhase.connected);
    expect(status.phase.runsService, isTrue);
    expect(status.persistent, isFalse);
  });
}
