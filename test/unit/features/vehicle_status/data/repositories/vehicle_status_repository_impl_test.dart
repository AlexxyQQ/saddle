import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage_bike.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/lap_trigger.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/features/vehicle_status/data/data_sources/local/preferences_track_records_data_source.dart';
import 'package:saddle/features/vehicle_status/data/repositories/vehicle_status_repository_impl.dart';
import 'package:saddle/features/vehicle_status/domain/entities/track_records.dart';
import 'package:saddle/features/vehicle_status/domain/entities/vehicle_status.dart';

import '../../../../../helpers/in_memory_preferences_store.dart';

class _MockGarageStore extends Mock implements IGarageStore {}

class _MockVehicleLink extends Mock implements IVehicleLink {}

void main() {
  late InMemoryPreferencesStore prefs;
  late PreferencesTrackRecordsDataSource recordsDataSource;
  late _MockGarageStore garage;
  late _MockVehicleLink link;
  late StreamController<Garage> garageChanges;
  late StreamController<VehicleLinkStatus> linkStatus;
  late StreamController<VehicleTelemetry> linkTelemetry;
  late StreamController<VehicleModel> linkModels;
  late Garage currentGarage;
  late VehicleLinkStatus currentStatus;
  late VehicleTelemetry currentTelemetry;
  late VehicleModel currentModel;
  late VehicleStatusRepositoryImpl repository;

  final bikeA = GarageBike(
    address: 'AA:BB:CC:00:00:01',
    name: 'RR310',
    added: DateTime(2026),
    model: VehicleModel.apacheRr310,
  );
  final bikeB = GarageBike(
    address: 'AA:BB:CC:00:00:02',
    name: 'RTR310',
    added: DateTime(2026),
    model: VehicleModel.apacheRtr310,
  );

  setUp(() {
    prefs = InMemoryPreferencesStore();
    recordsDataSource = PreferencesTrackRecordsDataSource(prefs: prefs);
    garage = _MockGarageStore();
    link = _MockVehicleLink();
    garageChanges = StreamController<Garage>.broadcast();
    linkStatus = StreamController<VehicleLinkStatus>.broadcast();
    linkTelemetry = StreamController<VehicleTelemetry>.broadcast();
    linkModels = StreamController<VehicleModel>.broadcast();
    currentGarage = Garage(
      bikes: [bikeA, bikeB],
      selectedAddress: bikeA.address,
    );
    currentStatus = VehicleLinkStatus.connected;
    currentTelemetry = const VehicleTelemetry();
    currentModel = VehicleModel.apacheRr310;

    when(() => garage.current).thenAnswer((_) => currentGarage);
    when(() => garage.changes).thenAnswer((_) => garageChanges.stream);
    when(() => link.currentStatus).thenAnswer((_) => currentStatus);
    when(() => link.status).thenAnswer((_) => linkStatus.stream);
    when(() => link.currentTelemetry).thenAnswer((_) => currentTelemetry);
    when(() => link.telemetry).thenAnswer((_) => linkTelemetry.stream);
    when(() => link.currentModel).thenAnswer((_) => currentModel);
    when(() => link.models).thenAnswer((_) => linkModels.stream);

    repository = VehicleStatusRepositoryImpl(
      garage: garage,
      link: link,
      records: recordsDataSource,
      throttle: Duration.zero,
    );
  });

  tearDown(() async {
    await garageChanges.close();
    await linkStatus.close();
    await linkTelemetry.close();
    await linkModels.close();
  });

  test(
    'persists personal bests separately per bike in preferences store',
    () async {
      final emitted = <VehicleStatus>[];
      final sub = repository.watch().listen(emitted.add);
      await Future<void>.delayed(Duration.zero);

      currentTelemetry = const VehicleTelemetry(
        lapNumber: 1,
        lapTimeCs: 6100,
        lapTrigger: LapTrigger.stop,
        zeroToSixtyTenths: 34,
        raceTopSpeedKmh: 148,
      );
      linkTelemetry.add(currentTelemetry);
      await Future<void>.delayed(Duration.zero);

      expect(
        recordsDataSource.read(address: bikeA.address),
        const TrackRecords(
          bestLapCs: 6100,
          bestZeroToSixtyTenths: 34,
          topSpeedKmh: 148,
        ),
      );
      expect(recordsDataSource.read(address: bikeB.address).isEmpty, isTrue);

      currentGarage = currentGarage.copyWith(selectedAddress: bikeB.address);
      currentTelemetry = const VehicleTelemetry(raceTopSpeedKmh: 130);
      garageChanges.add(currentGarage);
      await Future<void>.delayed(Duration.zero);

      expect(
        recordsDataSource.read(address: bikeB.address),
        const TrackRecords(topSpeedKmh: 130),
      );
      expect(emitted.last.model, VehicleModel.apacheRtr310);
      expect(emitted.last.records, const TrackRecords(topSpeedKmh: 130));

      currentGarage = currentGarage.copyWith(selectedAddress: bikeA.address);
      currentTelemetry = const VehicleTelemetry();
      garageChanges.add(currentGarage);
      await Future<void>.delayed(Duration.zero);

      expect(
        emitted.last.records,
        const TrackRecords(
          bestLapCs: 6100,
          bestZeroToSixtyTenths: 34,
          topSpeedKmh: 148,
        ),
      );

      await sub.cancel();
    },
  );

  test('resets session state on manual reset and on reconnect', () async {
    final emitted = <VehicleStatus>[];
    final sub = repository.watch().listen(emitted.add);
    await Future<void>.delayed(Duration.zero);

    currentTelemetry = const VehicleTelemetry(
      leanAngle: 35,
      lapNumber: 1,
      lapTimeCs: 6250,
      lapTrigger: LapTrigger.stop,
    );
    linkTelemetry.add(currentTelemetry);
    await Future<void>.delayed(Duration.zero);

    expect(emitted.last.maxLeanAngle, 35);
    expect(emitted.last.laps, hasLength(1));

    final resetResult = await repository.resetSession();
    expect(resetResult.isRight(), isTrue);
    await Future<void>.delayed(Duration.zero);

    expect(emitted.last.maxLeanAngle, isNull);
    expect(emitted.last.laps, isEmpty);
    expect(emitted.last.records.bestLapCs, 6250);

    currentTelemetry = const VehicleTelemetry(leanAngle: 29);
    linkTelemetry.add(currentTelemetry);
    await Future<void>.delayed(Duration.zero);
    expect(emitted.last.maxLeanAngle, 29);

    currentStatus = VehicleLinkStatus.disconnected;
    linkStatus.add(currentStatus);
    await Future<void>.delayed(Duration.zero);
    expect(emitted.last.maxLeanAngle, 29);

    currentStatus = VehicleLinkStatus.connected;
    linkStatus.add(currentStatus);
    await Future<void>.delayed(Duration.zero);
    expect(emitted.last.maxLeanAngle, isNull);

    await sub.cancel();
  });

  test('recovers cleanly when saved track records JSON is corrupt', () {
    prefs.values['${PreferencesTrackRecordsDataSource.keyPrefix}${bikeA.address}'] =
        '{not valid json';

    expect(
      recordsDataSource.read(address: bikeA.address),
      const TrackRecords(),
    );
  });
}
