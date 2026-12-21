import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';
import 'package:saddle/features/analytics/data/data_sources/local/ride_local_data_source.dart';
import 'package:saddle/features/analytics/data/data_sources/local/ride_settings_data_source.dart';
import 'package:saddle/features/analytics/data/data_sources/remote/ride_export_data_source.dart';
import 'package:saddle/features/analytics/data/repositories/ride_repository_impl.dart';
import 'package:saddle/features/analytics/domain/entities/ride_stop.dart';
import 'package:saddle/features/analytics/domain/entities/route_point.dart';
import 'package:saddle/features/analytics/domain/helpers/ride_zone.dart';

import '../../helpers/analytics_fixture.dart';

class _Local extends Mock implements IRideLocalDataSource {}

class _Garage extends Mock implements IGarageStore {}

class _Settings extends Mock implements IRideSettingsDataSource {}

class _Export extends Mock implements IRideExportDataSource {}

void main() {
  final local = _Local();
  final garage = _Garage();
  final settings = _Settings();
  final exporter = _Export();
  final repository = RideRepositoryImpl(
    local: local,
    garage: garage,
    settings: settings,
    exporter: exporter,
    zone: RideZone.universal,
  );
  setUp(
    () => when(
      () => garage.current,
    ).thenReturn(const Garage(selectedAddress: 'A')),
  );
  test('missing detail yields a failure', () async {
    when(() => local.ride(id: 2)).thenAnswer((_) async => null);
    expect((await repository.detail(id: 2)).isLeft(), isTrue);
  });
  test('storage exceptions become failures', () async {
    when(() => local.delete(id: 1)).thenThrow(const StorageException());
    expect((await repository.delete(id: 1)).isLeft(), isTrue);
  });
  test('detail includes ordered samples, turns, route and stops', () async {
    const route = [
      RoutePoint(t: 1000, latitude: 27.7, longitude: 85.3, speedKmh: 30),
    ];
    const stops = [
      RideStop(start: 2000, end: 9000, latitude: 27.7, longitude: 85.3),
    ];
    when(() => local.route(ride: 1)).thenAnswer((_) async => route);
    when(() => local.stops(ride: 1)).thenAnswer((_) async => stops);
    when(
      () => local.ride(id: 1),
    ).thenAnswer((_) async => AnalyticsFixture.ride);
    when(
      () => local.samples(ride: 1),
    ).thenAnswer((_) async => AnalyticsFixture.samples);
    when(
      () => local.turns(ride: 1),
    ).thenAnswer((_) async => AnalyticsFixture.turns);
    final detail = (await repository.detail(id: 1)).getRight().toNullable()!;
    expect(detail.samples, AnalyticsFixture.samples);
    expect(detail.turns, AnalyticsFixture.turns);
    expect(detail.route, route);
    expect(detail.stops, stops);
    expect(detail.mapRoute, route);
  });
  test('exports selected bike with Kotlin CSV columns and precision', () async {
    when(
      () => local.rides(bike: 'A'),
    ).thenAnswer((_) async => [AnalyticsFixture.ride]);
    when(
      () => exporter.share(
        csv: any(named: 'csv'),
        fileName: any(named: 'fileName'),
      ),
    ).thenAnswer((_) async {});
    expect((await repository.export()).getRight().toNullable(), isTrue);
    final csv =
        verify(
              () => exporter.share(
                csv: captureAny(named: 'csv'),
                fileName: 'saddle-rides.csv',
              ),
            ).captured.single
            as String;
    expect(
      csv.split('\n').first,
      'start,end,distance_km,duration_min,moving_min,avg_speed_kmh,max_speed_kmh,avg_economy_kmpl,fuel_used_level,odometer_start_km,odometer_end_km,sample,unconnected',
    );
    expect(csv.split('\n')[1].split(',').length, 13);
  });
  test('export marks unconnected rides and leaves timings empty', () async {
    when(() => local.rides(bike: 'A')).thenAnswer(
      (_) async => [AnalyticsFixture.ride.copyWith(unconnected: true)],
    );
    when(
      () => exporter.share(
        csv: any(named: 'csv'),
        fileName: any(named: 'fileName'),
      ),
    ).thenAnswer((_) async {});

    await repository.export();

    final csv =
        verify(
              () => exporter.share(
                csv: captureAny(named: 'csv'),
                fileName: 'saddle-rides.csv',
              ),
            ).captured.single
            as String;
    final row = csv.split('\n')[1].split(',');
    expect(row.sublist(3, 7), ['', '', '', '']);
    expect(row.sublist(11), ['no', 'yes']);
  });
}
