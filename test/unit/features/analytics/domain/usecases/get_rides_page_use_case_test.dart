import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/generic/domain/entities/page.dart';
import 'package:saddle/features/analytics/domain/params/ride_filter.dart';
import 'package:saddle/features/analytics/domain/repositories/ride_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/get_rides_page_use_case.dart';

class _Dependency extends Mock implements IRideRepository {}

void main() {
  test('GetRidesPage forwards page', () async {
    final dependency = _Dependency();
    final useCase = GetRidesPageUseCase(repository: dependency);
    const page = PageRequest(limit: 3, page: 2);
    const filter = RideFilter(starred: true);
    when(
      () => dependency.page(page: page, filter: filter),
    ).thenAnswer((_) async => const Left(Failure.unknown()));
    expect(
      (await useCase(page: page, filter: filter)).getLeft().toNullable(),
      const Failure.unknown(),
    );
    verify(() => dependency.page(page: page, filter: filter)).called(1);
  });
}
