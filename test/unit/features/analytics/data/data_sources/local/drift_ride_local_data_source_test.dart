import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/analytics/data/data_sources/local/drift_ride_local_data_source.dart';
import 'package:saddle/features/analytics/domain/entities/ride_stop.dart';
import 'package:saddle/features/analytics/domain/entities/route_point.dart';
import 'package:saddle/features/analytics/domain/helpers/ride_zone.dart';
import 'package:saddle/features/analytics/domain/params/ride_filter.dart';
import '../../../helpers/analytics_fixture.dart';

void main() {
  late AppDatabase db;
  late DriftRideLocalDataSource local;
  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    local = DriftRideLocalDataSource(database: db);
  });
  tearDown(() => db.close());
  test('ride storage keeps its column names', () async {
    const columns = {
      'rides':
          'id start end_t demo distance_m duration_s moving_s max_speed avg_speed avg_economy fuel_used odo_start odo_end bands hours maps_m odo_m speed_m nav_s bike name starred from_place to_place gps_m unconnected',
      'samples':
          'ride t latitude longitude speed odo trip fuel range_km rpm inst_eco avg_eco nav_left',
      'turns': 'ride t instruction maneuver to_turn left_m',
      'route_points': 'ride t latitude longitude speed accuracy',
      'stops': 'ride start end_t latitude longitude',
      'missed_rides': 'id bike from_odo to_odo from_t to_t prompted',
      'odometer_marks': 'bike odo t',
    };
    for (final entry in columns.entries) {
      final rows = await db
          .customSelect('PRAGMA table_info(${entry.key})')
          .get();
      expect(
        rows.map((row) => row.read<String>('name')),
        entry.value.split(' '),
      );
    }
  });
  test('save round-trips summary, places, samples and turns', () async {
    final fixture = AnalyticsFixture.params;
    final p = fixture.copyWith(
      samples: [
        fixture.samples.first.copyWith(latitude: 27.7, longitude: 85.3),
        ...fixture.samples.skip(1),
      ],
      route: const [
        RoutePoint(
          t: 1000,
          latitude: 27.7,
          longitude: 85.3,
          speedKmh: 36,
          accuracyM: 4,
        ),
        RoutePoint(t: 2000, latitude: 27.7001, longitude: 85.3, speedKmh: 0),
      ],
      stops: const [
        RideStop(start: 2000, end: 5000, latitude: 27.7001, longitude: 85.3),
      ],
    );
    final id = await local.save(params: p);
    final record = await local.ride(id: id);
    expect(record?.summary, p.summary);
    expect(record?.fromPlace, p.fromPlace);
    expect(record?.toPlace, p.toPlace);
    expect(await local.samples(ride: id), p.samples);
    expect(await local.turns(ride: id), p.turns);
    expect(await local.route(ride: id), p.route);
    expect(await local.stops(ride: id), p.stops);
    await local.delete(id: id);
    expect(await local.route(ride: id), isEmpty);
    expect(await local.stops(ride: id), isEmpty);
    expect(await local.ride(id: id), isNull);
    expect(await local.samples(ride: id), isEmpty);
    expect(await local.turns(ride: id), isEmpty);
  });
  test(
    'adoption, escaped search, starring and demo deletion preserve other rides',
    () async {
      final id = await local.save(params: AnalyticsFixture.params);
      final demo = await local.save(
        params: AnalyticsFixture.params.copyWith(demo: true, bike: 'B'),
      );
      await local.adoptUnassigned(bike: 'A');
      expect((await local.rides(bike: null)).map((r) => r.id), [demo, id]);
      await local.rename(id: id, name: '100%_');
      await local.setStarred(id: id, starred: true);
      final page = await local.page(
        filter: const RideFilter(bike: 'A', starred: true, query: '%_'),
        offset: 0,
        limit: 1,
        today: DateTime.utc(2026),
        zone: RideZone.universal,
      );
      expect(page.single.id, id);
      expect(page.single.bike, 'A');
      await local.deleteDemo();
      expect(await local.turns(ride: demo), isEmpty);
      expect(await local.samples(ride: demo), isEmpty);
      expect((await local.watchRides(bike: 'A').first).single.id, id);
    },
  );
}
