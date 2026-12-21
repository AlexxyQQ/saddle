import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/analytics/domain/repositories/ride_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/delete_ride_use_case.dart';

class _Dependency extends Mock implements IRideRepository {}

void main() {
  test('DeleteRide forwards delete', () async {
    final dependency = _Dependency();
    final useCase = DeleteRideUseCase(repository: dependency);

    when(
      () => dependency.delete(id: 4),
    ).thenAnswer((_) async => const Right(null));
    expect((await useCase(id: 4)).isRight(), isTrue);
    verify(() => dependency.delete(id: 4)).called(1);
  });
}
