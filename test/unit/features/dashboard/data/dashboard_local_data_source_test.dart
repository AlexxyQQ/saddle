import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/dashboard/data/data_sources/local/preferences_dashboard_data_source.dart';
import 'package:saddle/features/dashboard/data/models/parked_spot_model.dart';
import 'package:saddle/features/dashboard/data/models/vehicle_telemetry_model.dart';

import '../../../../helpers/in_memory_preferences_store.dart';

void main() {
  final prefs = InMemoryPreferencesStore();
  final local = PreferencesDashboardDataSource(prefs: prefs);
  test('round-trips durable telemetry fields per bike', () async {
    const model = VehicleTelemetryModel(
      fuelStep: 3,
      rangeKm: 80,
      averageEconomyKmpl: 42,
      odometerTenths: 12345,
      savedAt: 1700000000000,
    );
    await local.saveTelemetry(address: 'A', model: model);
    expect(
      jsonDecode(prefs.getString(key: 'dashboard.telemetry.A')!),
      model.toJson(),
    );
    expect(local.readTelemetry(address: 'A'), model);
    expect(local.readTelemetry(address: 'B'), isNull);
  });

  test('clears one bike snapshot', () async {
    const model = VehicleTelemetryModel(odometerTenths: 1, savedAt: 1);
    await local.saveTelemetry(address: 'A', model: model);
    await local.saveTelemetry(address: 'B', model: model);
    await local.clearTelemetry(address: 'A');
    expect(local.readTelemetry(address: 'A'), isNull);
    expect(local.readTelemetry(address: 'B'), model);
  });

  test('a snapshot without a timestamp or readings is not shown', () {
    expect(const VehicleTelemetryModel(odometerTenths: 1).toSnapshot(), isNull);
    expect(const VehicleTelemetryModel(savedAt: 1).toSnapshot(), isNull);
  });
  test('round-trips parking coordinates, time and label', () async {
    final model = ParkedSpotModel(
      latitude: 27.7,
      longitude: 85.3,
      parkedAt: DateTime.utc(2026),
      place: 'Indiranagar',
    );
    await local.saveParked(model: model);
    expect(
      jsonDecode(prefs.getString(key: 'dashboard.parked')!),
      model.toJson(),
    );
    expect(local.readParked(), model);
  });
}
