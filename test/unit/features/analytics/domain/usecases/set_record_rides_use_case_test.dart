import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/analytics/domain/repositories/ride_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/set_record_rides_use_case.dart';

class _Dependency extends Mock implements IRideRepository {}

void main() {
  test('SetRecordRides forwards setRecordRides', () async {
    final dependency = _Dependency();
    final useCase = SetRecordRidesUseCase(repository: dependency);

    when(
      () => dependency.setRecordRides(enabled: false),
    ).thenAnswer((_) async => const Right(null));
    expect((await useCase(enabled: false)).isRight(), isTrue);
    verify(() => dependency.setRecordRides(enabled: false)).called(1);
  });
}
