import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage_bike.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/care/data/data_sources/local/care_local_data_source.dart';
import 'package:saddle/features/care/data/data_sources/local/care_settings_data_source.dart';
import 'package:saddle/features/care/data/repositories/care_repository_impl.dart';
import 'package:saddle/features/care/data/services/care_fuel_anchor_sync.dart';
import 'package:saddle/features/care/domain/entities/bike_reading.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_settings.dart';
import 'package:saddle/features/care/domain/entities/care_snapshot.dart';
import 'package:saddle/features/care/domain/entities/fill.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/params/add_fill_params.dart';
import 'package:saddle/features/care/domain/params/record_service_params.dart';

import '../../helpers/fake_garage_store.dart';
import '../../helpers/fake_vehicle_link.dart';

class MockLocal extends Mock implements ICareLocalDataSource {}

class MockSettings extends Mock implements ICareSettingsDataSource {}

void main() {
  const fill = Fill(id: 1, t: 1, odometerTenths: 100, full: true, auto: false);
  const reading = BikeReading(t: 1, odometerTenths: 500, fuelBars: 3);
  final records = [CareRecord.initial(item: CareItem.engineOil)];

  late MockLocal local;
  late MockSettings settings;
  late FakeGarageStore garage;
  late FakeVehicleLink link;
  late CareRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(const AddFillParams(odometerTenths: 0, full: true));
    registerFallbackValue(fill);
    registerFallbackValue(records.first);
    registerFallbackValue(const CareSettings());
  });

  setUp(() {
    local = MockLocal();
    settings = MockSettings();
    garage = FakeGarageStore(selected: 'A');
    link = FakeVehicleLink();
    repository = CareRepositoryImpl(
      local: local,
      settings: settings,
      garage: garage,
      link: link,
      anchors: CareFuelAnchorSync(local: local, garage: garage, link: link),
      clock: () => DateTime.fromMillisecondsSinceEpoch(777),
    );
    when(
      () => local.watchFills(bike: any(named: 'bike')),
    ).thenAnswer((_) => Stream.value(const [fill]));
    when(
      () => local.watchRecords(bike: any(named: 'bike')),
    ).thenAnswer((_) => Stream.value(records));
    when(
      () => local.watchReading(bike: any(named: 'bike')),
    ).thenAnswer((_) => Stream.value(reading));
  });

  test('watch combines fills, records, reading and live odometer', () async {
    link.lastTelemetry = const VehicleTelemetry(odometerTenths: 900);
    final snapshot = await repository.watch().first;
    expect(
      snapshot,
      CareSnapshot(
        fills: const [fill],
        records: records,
        reading: reading,
        liveOdometerTenths: 900,
        model: link.model,
      ),
    );
    expect(snapshot.odometerTenths, 900);
    verify(() => local.watchFills(bike: 'A')).called(1);
  });

  test('watch drops the live odometer while disconnected', () async {
    link
      ..linkStatus = VehicleLinkStatus.disconnected
      ..lastTelemetry = const VehicleTelemetry(odometerTenths: 900);
    final snapshot = await repository.watch().first;
    expect(snapshot.liveOdometerTenths, isNull);
    expect(snapshot.odometerTenths, 500);
  });

  test('watch marks electric scooters', () async {
    link.model = VehicleModel.iqubeU829;
    expect((await repository.watch().first).ev, isTrue);
  });

  test('watch follows the selected bike', () async {
    final bikes = <String?>[];
    when(() => local.watchFills(bike: any(named: 'bike'))).thenAnswer((call) {
      bikes.add(call.namedArguments[#bike] as String?);
      return Stream.value(const [fill]);
    });
    final snapshots = repository.watch().take(2).toList();
    await pumpEventQueue();
    await garage.select(address: 'B');
    await snapshots;
    expect(bikes, ['A', 'B']);
  });

  test('watch turns storage errors into failures', () async {
    when(
      () => local.watchFills(bike: any(named: 'bike')),
    ).thenAnswer((_) => Stream.error(const StorageException()));
    await expectLater(
      repository.watch(),
      emitsError(
        isA<Failure>().having((f) => f.type, 'type', FailureType.storage),
      ),
    );
  });

  test('addFill stamps the selected bike and the clock', () async {
    when(
      () => local.addFill(
        bike: any(named: 'bike'),
        params: any(named: 'params'),
        t: any(named: 't'),
      ),
    ).thenAnswer((_) async => 1);
    const params = AddFillParams(odometerTenths: 10, full: true);
    expect(
      await repository.addFill(params: params),
      isA<Right<Failure, void>>(),
    );
    verify(() => local.addFill(bike: 'A', params: params, t: 777)).called(1);
  });

  test('updateFill, deleteFill and saveRecord forward', () async {
    when(
      () => local.updateFill(fill: any(named: 'fill')),
    ).thenAnswer((_) async {});
    when(() => local.deleteFill(id: any(named: 'id'))).thenAnswer((_) async {});
    when(
      () => local.saveRecord(
        bike: any(named: 'bike'),
        record: any(named: 'record'),
      ),
    ).thenAnswer((_) async {});
    await repository.updateFill(fill: fill);
    await repository.deleteFill(id: 3);
    await repository.saveRecord(record: records.first);
    verify(() => local.updateFill(fill: fill)).called(1);
    verify(() => local.deleteFill(id: 3)).called(1);
    verify(() => local.saveRecord(bike: 'A', record: records.first)).called(1);
  });

  group('servicing guide', () {
    final bike = GarageBike(
      address: 'A',
      name: 'Bike',
      added: DateTime(2026),
      model: VehicleModel.apacheRtr310,
      profile: VehicleProfile(
        serviceIntervalKm: 4500,
        insuranceExpiry: DateTime(2027, 2, 3),
        pucExpiry: DateTime(2027, 4, 5),
      ),
    );

    setUp(() {
      garage.current = Garage(bikes: [bike], selectedAddress: 'A');
      when(() => local.watchRecords(bike: any(named: 'bike'))).thenAnswer(
        (_) => Stream.value([
          for (final item in CareItem.values) CareRecord.initial(item: item),
        ]),
      );
    });

    test('watch carries the profile and the selected model', () async {
      final snapshot = await repository.watch().first;
      expect(snapshot.profile, bike.profile);
      expect(snapshot.model, VehicleModel.apacheRtr310);
    });

    test('engine oil follows the profile interval until customised', () async {
      final snapshot = await repository.watch().first;
      final oil = snapshot.records.firstWhere(
        (record) => record.item == CareItem.engineOil,
      );
      expect(oil.everyKm, 4500);
    });

    test('a customised interval is kept', () async {
      when(() => local.watchRecords(bike: any(named: 'bike'))).thenAnswer(
        (_) => Stream.value([
          const CareRecord(item: CareItem.engineOil, everyKm: 2500),
        ]),
      );
      final snapshot = await repository.watch().first;
      expect(snapshot.records.single.everyKm, 2500);
    });

    test('empty paper dates fall back to the profile expiries', () async {
      final snapshot = await repository.watch().first;
      DateTime? due(CareItem item) =>
          snapshot.records.firstWhere((record) => record.item == item).due;
      expect(due(CareItem.insurance), DateTime(2027, 2, 3));
      expect(due(CareItem.puc), DateTime(2027, 4, 5));
    });

    test('profile edits reach the stream', () async {
      final snapshots = repository.watch().take(2).toList();
      await pumpEventQueue();
      await garage.updateProfile(
        address: 'A',
        profile: bike.profile.copyWith(serviceIntervalKm: 3000),
      );
      final result = await snapshots;
      expect(result.last.profile.serviceIntervalKm, 3000);
    });

    test('recordService stores the last service and resets items', () async {
      when(() => local.records(bike: any(named: 'bike'))).thenAnswer(
        (_) async => [
          const CareRecord(item: CareItem.engineOil, everyKm: 2500),
          CareRecord.initial(item: CareItem.airFilter),
        ],
      );
      when(
        () => local.saveRecord(
          bike: any(named: 'bike'),
          record: any(named: 'record'),
        ),
      ).thenAnswer((_) async {});
      final result = await repository.recordService(
        params: RecordServiceParams(
          odometerTenths: 12345,
          date: DateTime(2026, 11, 6, 14, 30),
          items: const [CareItem.engineOil, CareItem.airFilter],
        ),
      );
      expect(result, isA<Right<Failure, void>>());
      final stored = garage.profiles['A']!;
      expect(stored.lastServiceOdometerKm, 1234);
      expect(stored.lastServiceDate, DateTime(2026, 11, 6));
      expect(stored.serviceIntervalKm, 4500);
      verify(
        () => local.saveRecord(
          bike: 'A',
          record: const CareRecord(
            item: CareItem.engineOil,
            everyKm: 2500,
            doneOdometerTenths: 12345,
          ),
        ),
      ).called(1);
      verify(
        () => local.saveRecord(
          bike: 'A',
          record: const CareRecord(
            item: CareItem.airFilter,
            everyKm: 12000,
            doneOdometerTenths: 12345,
          ),
        ),
      ).called(1);
    });

    test('recordService reports a storage failure', () async {
      when(
        () => local.records(bike: any(named: 'bike')),
      ).thenThrow(const StorageException());
      final result = await repository.recordService(
        params: RecordServiceParams(
          odometerTenths: 10,
          date: DateTime(2026),
          items: const [CareItem.engineOil],
        ),
      );
      expect(result.getLeft().toNullable()?.type, FailureType.storage);
    });
  });

  test('a storage error becomes a storage failure', () async {
    when(
      () => local.deleteFill(id: any(named: 'id')),
    ).thenThrow(const StorageException());
    final result = await repository.deleteFill(id: 1);
    expect(result.getLeft().toNullable()?.type, FailureType.storage);
  });

  test('settings read and save through the settings source', () async {
    when(() => settings.read()).thenReturn(const CareSettings(lowFuelKm: 30));
    when(
      () => settings.save(settings: any(named: 'settings')),
    ).thenAnswer((_) async {});
    expect(
      (await repository.settings()).getRight().toNullable(),
      const CareSettings(lowFuelKm: 30),
    );
    await repository.saveSettings(
      settings: const CareSettings(reminders: false),
    );
    verify(
      () => settings.save(settings: const CareSettings(reminders: false)),
    ).called(1);
  });

  group('learned mileage', () {
    Fill fillAt(int id, int km, double litres) => Fill(
      id: id,
      t: id,
      odometerTenths: km * 10,
      full: true,
      auto: false,
      litres: litres,
    );

    final bike = GarageBike(address: 'A', name: 'Comet', added: DateTime(2026));

    setUp(() {
      garage.current = Garage(bikes: [bike], selectedAddress: 'A');
      when(
        () => local.addFill(
          bike: any(named: 'bike'),
          params: any(named: 'params'),
          t: any(named: 't'),
        ),
      ).thenAnswer((_) async => 1);
      when(
        () => local.updateFill(fill: any(named: 'fill')),
      ).thenAnswer((_) async {});
      when(
        () => local.deleteFill(id: any(named: 'id')),
      ).thenAnswer((_) async {});
    });

    void fills(List<Fill> list) => when(
      () => local.watchFills(bike: any(named: 'bike')),
    ).thenAnswer((_) => Stream.value(list));

    final ready = [fillAt(1, 0, 5), fillAt(2, 250, 5), fillAt(3, 450, 4)];

    test('adding a fill stores the mileage of the full tank spans', () async {
      fills(ready);
      await repository.addFill(
        params: const AddFillParams(odometerTenths: 4500, full: true),
      );
      expect(garage.learned, {'A': closeTo(50, 0.001)});
      expect(garage.current.selected?.profile.learnedKmpl, closeTo(50, 0.001));
    });

    test('one span is not enough to learn from', () async {
      fills(ready.take(2).toList());
      await repository.addFill(
        params: const AddFillParams(odometerTenths: 2500, full: true),
      );
      expect(garage.learned, isEmpty);
    });

    test('editing a fill refreshes the stored mileage', () async {
      fills(ready);
      await repository.updateFill(fill: ready.last);
      expect(garage.learned['A'], closeTo(50, 0.001));
    });

    test('deleting down to one span clears the stored mileage', () async {
      fills(ready);
      await repository.updateFill(fill: ready.last);
      fills(ready.take(2).toList());
      await repository.deleteFill(id: 3);
      expect(garage.learned['A'], isNull);
      expect(garage.learned.containsKey('A'), isTrue);
    });

    test('an unchanged mileage is not written again', () async {
      fills(ready);
      await repository.updateFill(fill: ready.last);
      garage.learned.clear();
      await repository.updateFill(fill: ready.last);
      expect(garage.learned, isEmpty);
    });

    void changing({required List<Fill> from, required List<Fill> to}) {
      var current = from;
      when(
        () => local.watchFills(bike: any(named: 'bike')),
      ).thenAnswer((_) => Stream.value(current));
      when(
        () => local.addFill(
          bike: any(named: 'bike'),
          params: any(named: 'params'),
          t: any(named: 't'),
        ),
      ).thenAnswer((_) async {
        current = to;
        return 1;
      });
      when(() => local.updateFill(fill: any(named: 'fill'))).thenAnswer((
        _,
      ) async {
        current = to;
      });
      when(() => local.deleteFill(id: any(named: 'id'))).thenAnswer((_) async {
        current = to;
      });
    }

    const tank = 5.0;
    Matcher anchorAt(int tenths) =>
        equals([(address: 'A', odometerTenths: tenths, litres: tank)]);

    setUp(() {
      garage.current = Garage(
        bikes: [
          bike.copyWith(
            profile: const VehicleProfile(tankLitres: tank, ratedKmpl: 40),
          ),
        ],
        selectedAddress: 'A',
      );
    });

    test('adding a full fill anchors a full tank', () async {
      changing(from: const [], to: [fillAt(1, 100, 4)]);
      await repository.addFill(
        params: const AddFillParams(odometerTenths: 1000, full: true),
      );
      expect(garage.anchors, anchorAt(1000));
    });

    test('a partial fill is worked out with the learned mileage', () async {
      final partial = fillAt(4, 550, 1).copyWith(full: false);
      changing(from: ready, to: [...ready, partial]);
      await repository.addFill(
        params: const AddFillParams(odometerTenths: 5500, full: false),
      );
      expect(garage.anchors.single.odometerTenths, 5500);
      expect(garage.anchors.single.litres, closeTo(4, 0.001));
    });

    test('editing only the cost keeps newer gauge corrections', () async {
      changing(from: ready, to: ready);
      await repository.updateFill(fill: ready.last);
      expect(garage.anchors, isEmpty);
    });

    test('a deleted fill does not leave its anchor behind', () async {
      changing(from: ready, to: ready.take(2).toList());
      await repository.deleteFill(id: 3);
      expect(garage.anchors, anchorAt(2500));
    });

    test('deleting the only full fill clears the anchor', () async {
      changing(from: ready.take(1).toList(), to: const []);
      await repository.deleteFill(id: 1);
      expect(garage.anchors, [
        (address: 'A', odometerTenths: null, litres: null),
      ]);
    });

    test('electric scooters get no anchor', () async {
      link.model = VehicleModel.iqubeU829;
      changing(from: const [], to: [fillAt(1, 100, 4)]);
      await repository.addFill(
        params: const AddFillParams(odometerTenths: 1000, full: true),
      );
      expect(garage.anchors, isEmpty);
    });
  });
}
