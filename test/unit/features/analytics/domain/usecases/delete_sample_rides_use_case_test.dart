import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/analytics/domain/repositories/ride_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/delete_sample_rides_use_case.dart';

class _Dependency extends Mock implements IRideRepository {}

void main() {
  test('DeleteSampleRides forwards deleteSamples', () async {
    final dependency = _Dependency();
    final useCase = DeleteSampleRidesUseCase(repository: dependency);

    when(
      () => dependency.deleteSamples(),
    ).thenAnswer((_) async => const Right(null));
    expect((await useCase()).isRight(), isTrue);
    verify(() => dependency.deleteSamples()).called(1);
  });
}
