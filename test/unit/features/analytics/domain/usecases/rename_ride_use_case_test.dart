import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/analytics/domain/repositories/ride_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/rename_ride_use_case.dart';

class _Dependency extends Mock implements IRideRepository {}

void main() {
  test('RenameRide forwards rename', () async {
    final dependency = _Dependency();
    final useCase = RenameRideUseCase(repository: dependency);

    when(
      () => dependency.rename(id: 4, name: 'Work'),
    ).thenAnswer((_) async => const Right(null));
    expect((await useCase(id: 4, name: ' Work ')).isRight(), isTrue);
    verify(() => dependency.rename(id: 4, name: 'Work')).called(1);
  });
}
