import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/analytics/domain/repositories/ride_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/get_record_rides_use_case.dart';

class _Dependency extends Mock implements IRideRepository {}

void main() {
  test('GetRecordRides forwards recordRides', () async {
    final dependency = _Dependency();
    final useCase = GetRecordRidesUseCase(repository: dependency);

    when(
      () => dependency.recordRides(),
    ).thenAnswer((_) async => const Right(false));
    expect((await useCase()).getRight().toNullable(), false);
    verify(() => dependency.recordRides()).called(1);
  });
}
