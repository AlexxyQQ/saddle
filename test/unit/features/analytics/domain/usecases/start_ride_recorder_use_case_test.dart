import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/analytics/domain/services/ride_recorder.dart';
import 'package:saddle/features/analytics/domain/usecases/start_ride_recorder_use_case.dart';

class _Dependency extends Mock implements IRideRecorder {}

void main() {
  test('StartRideRecorder forwards start', () {
    final dependency = _Dependency();
    final useCase = StartRideRecorderUseCase(recorder: dependency);

    useCase();
    verify(() => dependency.start()).called(1);
  });
}
