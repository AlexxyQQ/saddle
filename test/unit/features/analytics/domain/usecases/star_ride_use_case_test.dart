import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/analytics/domain/repositories/ride_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/star_ride_use_case.dart';

class _Dependency extends Mock implements IRideRepository {}

void main() {
  test('StarRide forwards setStarred', () async {
    final dependency = _Dependency();
    final useCase = StarRideUseCase(repository: dependency);

    when(
      () => dependency.setStarred(id: 4, starred: true),
    ).thenAnswer((_) async => const Right(null));
    expect((await useCase(id: 4, starred: true)).isRight(), isTrue);
    verify(() => dependency.setStarred(id: 4, starred: true)).called(1);
  });
}
