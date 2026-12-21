import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/analytics/domain/entities/ride_record.dart';
import 'package:saddle/features/analytics/domain/repositories/ride_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/watch_rides_use_case.dart';

class _Dependency extends Mock implements IRideRepository {}

void main() {
  test('WatchRides forwards watchRides', () {
    final dependency = _Dependency();
    final useCase = WatchRidesUseCase(repository: dependency);

    const stream = Stream<List<RideRecord>>.empty();
    when(() => dependency.watchRides()).thenAnswer((_) => stream);
    expect(useCase(), same(stream));
    verify(() => dependency.watchRides()).called(1);
  });
}
