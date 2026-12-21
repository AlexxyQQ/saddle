import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/analytics/data/data_sources/local/drift_missed_ride_local_data_source.dart';
import 'package:saddle/features/analytics/data/data_sources/local/ride_settings_data_source.dart';
import 'package:saddle/features/analytics/data/services/vehicle_missed_ride_detector.dart';

class _Link extends Fake implements IVehicleLink {
  final statuses = StreamController<VehicleLinkStatus>.broadcast(sync: true);
  final readings = StreamController<VehicleTelemetry>.broadcast(sync: true);

  @override
  VehicleLinkStatus currentStatus = VehicleLinkStatus.disconnected;

  @override
  String? currentAddress;

  @override
  VehicleTelemetry currentTelemetry = const VehicleTelemetry();

  @override
  Stream<VehicleLinkStatus> get status => statuses.stream;

  @override
  Stream<VehicleTelemetry> get telemetry => readings.stream;

  @override
  Future<void> dispose() async {
    await statuses.close();
    await readings.close();
  }
}

class _Garage extends Mock implements IGarageStore {}

class _Settings extends Mock implements IRideSettingsDataSource {}

void main() {
  late AppDatabase db;
  late _Link link;
  late _Garage garage;
  late _Settings settings;
  late VehicleMissedRideDetector detector;
  var minutes = 0;

  int at(int minute) =>
      DateTime.utc(2026, 12, 18, 18, minute).millisecondsSinceEpoch;

  VehicleMissedRideDetector build({Duration jumpHold = Duration.zero}) =>
      VehicleMissedRideDetector(
        link: link,
        local: DriftMissedRideLocalDataSource(database: db),
        settings: settings,
        garage: garage,
        clock: () => DateTime.utc(2026, 12, 18, 18, minutes),
        jumpHold: jumpHold,
      );

  void select(String bike) =>
      when(() => garage.current).thenReturn(Garage(selectedAddress: bike));

  Future<void> connect([String bike = 'A']) async {
    link
      ..currentAddress = bike
      ..currentStatus = VehicleLinkStatus.connected
      ..statuses.add(VehicleLinkStatus.connected);
    await pumpEventQueue();
  }

  Future<void> drop([
    VehicleLinkStatus status = VehicleLinkStatus.disconnected,
  ]) async {
    link
      ..currentStatus = status
      ..statuses.add(status);
    await pumpEventQueue();
  }

  Future<void> read(int tenths) async {
    link.currentTelemetry = VehicleTelemetry(odometerTenths: tenths);
    link.readings.add(link.currentTelemetry);
    await pumpEventQueue();
  }

  Future<List<(String, int, int, int, int)>> gaps() async => [
    for (final row in await db.select(db.missedRidesTable).get())
      (row.bike, row.fromOdo, row.toOdo, row.fromT, row.toT),
  ];

  Future<OdometerMarkRow?> mark([String bike = 'A']) => (db.select(
    db.odometerMarksTable,
  )..where((r) => r.bike.equals(bike))).getSingleOrNull();

  setUp(() {
    minutes = 0;
    db = AppDatabase(executor: NativeDatabase.memory());
    link = _Link();
    garage = _Garage();
    settings = _Settings();
    select('A');
    when(settings.recordRides).thenReturn(true);
    detector = build()..start();
  });

  tearDown(() async {
    await detector.stop();
    await link.dispose();
    await db.close();
  });

  test('the first odometer is stored without a gap', () async {
    await connect();
    await read(10000);

    expect((await mark())?.odo, 10000);
    expect(await gaps(), isEmpty);
  });

  test('a connected ride is persisted each whole km without gaps', () async {
    await connect();
    await read(10000);
    for (var tenths = 10001; tenths <= 10009; tenths++) {
      await read(tenths);
    }
    expect((await mark())?.odo, 10000);

    await read(10010);
    await read(10014);

    expect((await mark())?.odo, 10010);
    expect(await gaps(), isEmpty);
  });

  test('disconnecting stores the last odometer and when it was seen', () async {
    await connect();
    await read(10000);
    await read(10004);
    minutes = 5;
    await read(10004);
    await drop();

    expect((await mark())?.odo, 10004);
    expect((await mark())?.t, at(5));
  });

  test('stopping stores the last odometer', () async {
    await connect();
    await read(10000);
    await read(10006);

    await detector.stop();

    expect((await mark())?.odo, 10006);
  });

  test('a jump of 1 km is one unconnected gap', () async {
    await connect();
    await read(10000);
    await drop();
    minutes = 30;
    await connect();

    await read(10010);
    await read(10011);

    expect(await gaps(), [('A', 10000, 10010, at(0), at(30))]);
    expect((await mark())?.odo, 10010);
  });

  test('a jump under 1 km is not a gap', () async {
    await connect();
    await read(10000);
    await drop();
    await connect();

    await read(10009);

    expect(await gaps(), isEmpty);
  });

  test('a stale odometer after reconnecting does not move since', () async {
    await connect();
    await read(10000);
    await drop(VehicleLinkStatus.connecting);
    minutes = 40;
    await connect();
    await read(10000);
    minutes = 41;

    await read(10124);

    expect(await gaps(), [('A', 10000, 10124, at(0), at(41))]);
  });

  test('a lower odometer replaces the mark without a gap', () async {
    await connect();
    await read(10000);

    await read(200);

    expect((await mark())?.odo, 200);
    expect(await gaps(), isEmpty);
  });

  for (final glitch in [200, 90000]) {
    test('one odd reading of $glitch is neither a gap nor a mark', () async {
      await detector.stop();
      const hold = Duration(milliseconds: 40);
      detector = build(jumpHold: hold)..start();
      await connect();
      await read(10000);

      await read(glitch);
      await read(10001);
      await Future<void>.delayed(hold * 2);
      await read(10002);
      await detector.stop();

      expect((await mark())?.odo, 10002);
      expect(await gaps(), isEmpty);
    });
  }

  test('a jump is recorded while the scooter sends nothing new', () async {
    await detector.stop();
    const hold = Duration(milliseconds: 40);
    detector = build(jumpHold: hold)..start();
    await connect();
    await read(10000);
    await read(10050);
    expect(await gaps(), isEmpty);

    await Future<void>.delayed(hold * 2);
    await pumpEventQueue();

    expect(await gaps(), [('A', 10000, 10050, at(0), at(0))]);
  });

  test('telemetry is ignored while the link is not connected', () async {
    await connect();
    await read(10000);
    await drop(VehicleLinkStatus.connecting);

    await read(10500);

    expect((await mark())?.odo, 10000);
    expect(await gaps(), isEmpty);
  });

  test('an empty or missing odometer never replaces the mark', () async {
    await connect();
    await read(10000);

    await read(0);
    link.readings.add(const VehicleTelemetry());
    await read(10001);

    expect(await gaps(), isEmpty);
  });

  test('the previous bike is never applied to a new selection', () async {
    await db.customStatement("INSERT INTO odometer_marks VALUES ('B', 500, 1)");
    await connect();
    await read(10000);
    await read(10005);

    select('B');
    await read(10006);
    expect((await mark('B'))?.odo, 500);
    expect(await gaps(), isEmpty);

    await drop();
    await connect('B');
    await read(520);

    expect((await mark())?.odo, 10005);
    expect((await gaps()).single, ('B', 500, 520, 1, at(0)));
  });

  test('switching bikes keeps the previous bike odometer', () async {
    await connect();
    await read(10000);
    await read(10007);

    select('B');
    link.currentAddress = 'B';
    await read(300);

    expect((await mark())?.odo, 10007);
    expect((await mark('B'))?.odo, 300);
    expect(await gaps(), isEmpty);
  });

  test('with ride recording off the mark advances without a gap', () async {
    when(settings.recordRides).thenReturn(false);
    await connect();
    await read(10000);

    await read(10200);
    when(settings.recordRides).thenReturn(true);
    await read(10201);

    expect((await mark())?.odo, 10200);
    expect(await gaps(), isEmpty);
  });

  test('a gap is not reported again after a restart', () async {
    await connect();
    await read(10000);
    await read(10100);
    await detector.stop();

    detector = build()..start();
    await read(10100);
    await read(10101);

    expect(await gaps(), hasLength(1));
  });

  test('a restart without stopping does not invent a gap', () async {
    await connect();
    await read(10000);
    await read(10009);

    final restarted = build()..start();
    addTearDown(restarted.stop);
    await read(10009);

    expect(await gaps(), isEmpty);
  });

  test('a link drop during a ride only counts the distance between', () async {
    await connect();
    await read(10000);
    await read(10005);
    await read(10009);
    await drop(VehicleLinkStatus.connecting);
    await connect();
    await read(10009);

    await read(10035);

    expect(await gaps(), [('A', 10009, 10035, at(0), at(0))]);
  });

  test('a failed save keeps the gap for the next reading', () async {
    await connect();
    await read(10000);
    await db.customStatement(
      'CREATE TRIGGER fail_mark BEFORE UPDATE ON odometer_marks '
      "BEGIN SELECT RAISE(ABORT, 'no'); END",
    );

    await read(10100);
    expect(await gaps(), isEmpty);
    expect((await mark())?.odo, 10000);

    await db.customStatement('DROP TRIGGER fail_mark');
    await read(10101);

    expect(await gaps(), [('A', 10000, 10101, at(0), at(0))]);
  });
}
