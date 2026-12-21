import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/analytics/domain/repositories/ride_repository.dart';
import 'package:saddle/features/analytics/domain/usecases/export_rides_use_case.dart';

class _Dependency extends Mock implements IRideRepository {}

void main() {
  test('ExportRides forwards export', () async {
    final dependency = _Dependency();
    final useCase = ExportRidesUseCase(repository: dependency);

    when(() => dependency.export()).thenAnswer((_) async => const Right(true));
    expect((await useCase()).getRight().toNullable(), true);
    verify(() => dependency.export()).called(1);
  });
}
