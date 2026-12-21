import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/onboarding/domain/entities/vehicle.dart';
import 'package:saddle/features/onboarding/domain/enums/pairing_status.dart';

void main() {
  Vehicle at(int rssi) => Vehicle(id: 'AA:BB', name: 'TVSBT01', rssi: rssi);

  test('a signal at the measured power reads as one metre', () {
    expect(at(Vehicle.measuredPowerAtOneMetre).distanceMeters, 1);
  });

  test('a weaker signal reads as further away', () {
    expect(at(-79).distanceMeters, closeTo(10, 0.001));
    expect(at(-69).distanceMeters, greaterThan(at(-59).distanceMeters));
  });

  test('the radar sweeps until the scan settles', () {
    expect(PairingStatus.scanning.isSweeping, isTrue);
    expect(PairingStatus.ready.isSweeping, isTrue);
    expect(PairingStatus.pairing.isSweeping, isTrue);
    expect(PairingStatus.connected.isSweeping, isFalse);
    expect(PairingStatus.failure.isSweeping, isFalse);
  });
}
