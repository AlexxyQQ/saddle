import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/analytics/domain/entities/missed_ride.dart';
import 'package:saddle/features/analytics/domain/repositories/missed_ride_repository.dart';
import 'package:saddle/features/analytics/domain/services/missed_ride_detector.dart';
import 'package:saddle/features/analytics/domain/usecases/dismiss_missed_ride_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/mark_missed_ride_prompted_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/record_missed_ride_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/start_missed_ride_detector_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/watch_missed_rides_use_case.dart';

class _Repository extends Mock implements IMissedRideRepository {}

class _Detector extends Mock implements IMissedRideDetector {}

void main() {
  late _Repository repository;
  setUp(() => repository = _Repository());

  test('watch forwards the repository stream', () {
    const stream = Stream<List<MissedRide>>.empty();
    when(repository.watch).thenAnswer((_) => stream);

    expect(WatchMissedRidesUseCase(repository: repository)(), same(stream));
  });

  test('record, dismiss and prompted forward the id', () async {
    when(
      () => repository.record(id: 1),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => repository.dismiss(id: 2),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => repository.markPrompted(id: 3),
    ).thenAnswer((_) async => const Right(null));

    await RecordMissedRideUseCase(repository: repository)(id: 1);
    await DismissMissedRideUseCase(repository: repository)(id: 2);
    await MarkMissedRidePromptedUseCase(repository: repository)(id: 3);

    verify(() => repository.record(id: 1)).called(1);
    verify(() => repository.dismiss(id: 2)).called(1);
    verify(() => repository.markPrompted(id: 3)).called(1);
  });

  test('start starts the detector', () {
    final detector = _Detector();

    StartMissedRideDetectorUseCase(detector: detector)();

    verify(detector.start).called(1);
  });
}
