import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/dashboard/data/data_sources/local/preferences_dashboard_data_source.dart';
import 'package:saddle/features/dashboard/data/data_sources/remote/parking_location_data_source.dart';
import 'package:saddle/features/dashboard/data/repositories/parking_repository_impl.dart';

import '../../../../helpers/in_memory_preferences_store.dart';

class _Location extends Mock implements IParkingLocationDataSource {}

void main() {
  late _Location location;
  late ParkingRepositoryImpl repository;
  final time = DateTime.utc(2026, 5);
  setUp(() {
    location = _Location();
    repository = ParkingRepositoryImpl(
      local: PreferencesDashboardDataSource(prefs: InMemoryPreferencesStore()),
      location: location,
      now: () => time,
    );
  });
  test(
    'geocoding failure preserves the coordinates and parking time',
    () async {
      when(
        location.currentPosition,
      ).thenAnswer((_) async => (latitude: 12.9, longitude: 77.6));
      when(
        () => location.place(latitude: 12.9, longitude: 77.6),
      ).thenThrow(const NetworkException());
      final spot = (await repository.recordParking()).toNullable()!;
      expect(spot.latitude, 12.9);
      expect(spot.longitude, 77.6);
      expect(spot.parkedAt, time);
      expect(spot.place, isNull);
      expect((await repository.lastParked()).toNullable(), spot);
    },
  );
  test('unavailable location returns a permission failure', () async {
    when(location.currentPosition).thenThrow(const PermissionException());
    expect(
      (await repository.recordParking()).getLeft().toNullable()?.type,
      FailureType.permission,
    );
    expect((await repository.lastParked()).toNullable(), isNull);
  });
}
