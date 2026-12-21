import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/vehicle/domain/enums/ride_location_state.dart';
import 'package:saddle/features/analytics/domain/services/ride_recorder.dart';
import 'package:saddle/features/analytics/domain/usecases/watch_recording_use_case.dart';

class _Dependency extends Mock implements IRideRecorder {}

void main() {
  test('WatchRecording forwards watchRecording', () {
    final dependency = _Dependency();
    final useCase = WatchRecordingUseCase(recorder: dependency);

    const stream = Stream<bool>.empty();
    when(() => dependency.watchRecording()).thenAnswer((_) => stream);
    expect(useCase(), same(stream));
    verify(() => dependency.watchRecording()).called(1);
  });

  test('WatchRecording forwards watchLocation', () {
    final dependency = _Dependency();
    final useCase = WatchRecordingUseCase(recorder: dependency);

    const stream = Stream<RideLocationState>.empty();
    when(() => dependency.watchLocation()).thenAnswer((_) => stream);
    expect(useCase.watchLocation(), same(stream));
    verify(() => dependency.watchLocation()).called(1);
  });
}
