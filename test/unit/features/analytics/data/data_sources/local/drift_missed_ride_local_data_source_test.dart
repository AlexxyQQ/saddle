import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/analytics/data/data_sources/local/drift_missed_ride_local_data_source.dart';
import 'package:saddle/features/analytics/data/data_sources/local/drift_ride_local_data_source.dart';
import 'package:saddle/features/analytics/domain/entities/odometer_mark.dart';
import 'package:saddle/features/analytics/domain/enums/distance_source.dart';
import 'package:saddle/features/analytics/domain/enums/ride_sort.dart';
import 'package:saddle/features/analytics/domain/helpers/ride_zone.dart';
import 'package:saddle/features/analytics/domain/params/ride_filter.dart';

import '../../../helpers/analytics_fixture.dart';

void main() {
  late AppDatabase db;
  late DriftMissedRideLocalDataSource local;
  late DriftRideLocalDataSource rides;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    local = DriftMissedRideLocalDataSource(database: db);
    rides = DriftRideLocalDataSource(database: db);
  });
  tearDown(() => db.close());

  Future<int> gap({String bike = 'A', int from = 1000, int to = 1124}) async {
    await local.recordGap(
      from: OdometerMark(bike: bike, odometerTenths: from, t: from),
      to: OdometerMark(bike: bike, odometerTenths: to, t: to),
    );
    return (await local.watch(bike: bike).first).first.id;
  }

  test('recording a gap stores it with the advanced mark', () async {
    await gap();

    expect((await local.watch(bike: 'A').first).single.distanceM, 12400);
    expect((await local.mark(bike: 'A'))?.odometerTenths, 1124);
  });

  test('pending gaps are per bike and newest first', () async {
    await gap();
    await gap(bike: 'B', from: 10, to: 30);
    await gap(from: 1124, to: 1200);

    final pending = await local.watch(bike: 'A').first;

    expect(pending.map((ride) => ride.toOdometerTenths), [1200, 1124]);
  });

  test('a recorded gap becomes one unconnected ride', () async {
    final id = await gap();

    await local.record(id: id);

    final ride = (await rides.rides(bike: 'A')).single;
    expect(ride.unconnected, isTrue);
    expect(ride.bike, 'A');
    expect(ride.summary.distanceM, 12400);
    expect(ride.summary.source, DistanceSource.odometer);
    expect(ride.summary.odometerStartTenths, 1000);
    expect(ride.summary.odometerEndTenths, 1124);
    expect((ride.summary.start, ride.summary.end), (1124, 1124));
    expect((ride.summary.durationS, ride.summary.movingS), (0, 0));
    expect(ride.summary.maxSpeedKmh, 0);
    expect(await rides.samples(ride: ride.id), isEmpty);
    expect(await local.watch(bike: 'A').first, isEmpty);
  });

  test('recording twice at once creates one ride', () async {
    final id = await gap();

    await Future.wait([local.record(id: id), local.record(id: id)]);

    expect(await rides.rides(bike: 'A'), hasLength(1));
  });

  test('a failed record keeps the gap and adds no ride', () async {
    final id = await gap();
    await db.customStatement(
      'CREATE TRIGGER fail_delete BEFORE DELETE ON missed_rides '
      "BEGIN SELECT RAISE(ABORT, 'no'); END",
    );

    await expectLater(local.record(id: id), throwsA(isA<StorageException>()));

    expect(await rides.rides(bike: 'A'), isEmpty);
    expect(await local.watch(bike: 'A').first, hasLength(1));
  });

  test('a missing gap is ignored', () async {
    await local.record(id: 99);
    await local.dismiss(id: 99);
    await local.markPrompted(id: 99);

    expect(await rides.rides(bike: null), isEmpty);
  });

  test('dismissing removes the gap without a ride', () async {
    final id = await gap();

    await local.dismiss(id: id);

    expect(await local.watch(bike: 'A').first, isEmpty);
    expect(await rides.rides(bike: 'A'), isEmpty);
  });

  test('a prompted gap stays pending', () async {
    final id = await gap();

    await local.markPrompted(id: id);

    expect((await local.watch(bike: 'A').first).single.prompted, isTrue);
  });

  test('unconnected rides sort last by speed and by time', () async {
    final timed = await rides.save(params: AnalyticsFixture.params);
    await local.record(id: await gap());

    for (final sort in [RideSort.fastest, RideSort.longestTime]) {
      final page = await rides.page(
        filter: RideFilter(sort: sort),
        offset: 0,
        limit: 10,
        today: DateTime.utc(2026),
        zone: RideZone.universal,
      );
      expect((page.first.id, page.last.unconnected), (timed, true));
    }
  });
}
