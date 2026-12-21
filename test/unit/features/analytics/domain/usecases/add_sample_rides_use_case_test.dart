import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/analytics/domain/repositories/ride_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/add_sample_rides_use_case.dart';

class _Dependency extends Mock implements IRideRepository {}

void main() {
  test('AddSampleRides forwards addSamples', () async {
    final dependency = _Dependency();
    final useCase = AddSampleRidesUseCase(repository: dependency);

    when(
      () => dependency.addSamples(),
    ).thenAnswer((_) async => const Right(null));
    expect((await useCase()).isRight(), isTrue);
    verify(() => dependency.addSamples()).called(1);
  });
}
