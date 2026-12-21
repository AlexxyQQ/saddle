import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';
import 'package:saddle/features/analytics/data/data_sources/local/missed_ride_local_data_source.dart';
import 'package:saddle/features/analytics/data/repositories/missed_ride_repository_impl.dart';
import 'package:saddle/features/analytics/domain/entities/missed_ride.dart';

class _Local extends Mock implements IMissedRideLocalDataSource {}

class _Garage extends Mock implements IGarageStore {}

void main() {
  const ride = MissedRide(
    id: 1,
    bike: 'B',
    fromOdometerTenths: 10,
    toOdometerTenths: 30,
    fromT: 1,
    toT: 2,
  );
  late _Local local;
  late _Garage garage;
  late StreamController<Garage> changes;
  late MissedRideRepositoryImpl repository;

  setUp(() {
    local = _Local();
    garage = _Garage();
    changes = StreamController<Garage>.broadcast(sync: true);
    when(() => garage.current).thenReturn(const Garage());
    when(() => garage.changes).thenAnswer((_) => changes.stream);
    repository = MissedRideRepositoryImpl(local: local, garage: garage);
  });
  tearDown(() => changes.close());

  test('watches the gaps of the selected bike', () async {
    when(
      () => local.watch(bike: 'B'),
    ).thenAnswer((_) => Stream.value(const [ride]));
    final seen = <List<MissedRide>>[];
    final sub = repository.watch().listen(seen.add);
    addTearDown(sub.cancel);
    await pumpEventQueue();

    changes.add(const Garage(selectedAddress: 'B'));
    await pumpEventQueue();

    expect(seen, [
      <MissedRide>[],
      [ride],
    ]);
  });

  test('stream errors become failures', () async {
    when(() => garage.current).thenReturn(const Garage(selectedAddress: 'B'));
    when(
      () => local.watch(bike: 'B'),
    ).thenAnswer((_) => Stream.error(const StorageException()));

    await expectLater(repository.watch(), emitsError(isA<Failure>()));
  });

  test('record, dismiss and prompted forward to storage', () async {
    when(() => local.record(id: 1)).thenAnswer((_) async {});
    when(() => local.dismiss(id: 1)).thenAnswer((_) async {});
    when(() => local.markPrompted(id: 1)).thenAnswer((_) async {});

    expect((await repository.record(id: 1)).isRight(), isTrue);
    expect((await repository.dismiss(id: 1)).isRight(), isTrue);
    expect((await repository.markPrompted(id: 1)).isRight(), isTrue);
  });

  test('storage exceptions become failures', () async {
    when(() => local.record(id: 1)).thenThrow(const StorageException());

    expect((await repository.record(id: 1)).isLeft(), isTrue);
  });
}
