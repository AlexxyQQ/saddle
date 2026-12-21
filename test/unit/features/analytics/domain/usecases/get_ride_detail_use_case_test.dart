import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/analytics/domain/repositories/ride_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/get_ride_detail_use_case.dart';

class _Dependency extends Mock implements IRideRepository {}

void main() {
  test('GetRideDetail forwards detail', () async {
    final dependency = _Dependency();
    final useCase = GetRideDetailUseCase(repository: dependency);

    when(
      () => dependency.detail(id: 4),
    ).thenAnswer((_) async => const Left(Failure.unknown()));
    expect(
      (await useCase(id: 4)).getLeft().toNullable(),
      const Failure.unknown(),
    );
    verify(() => dependency.detail(id: 4)).called(1);
  });
}
