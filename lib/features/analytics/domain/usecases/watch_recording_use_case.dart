import 'package:injectable/injectable.dart';

import '../../../../core/services/vehicle/domain/enums/ride_location_state.dart';
import '../entities/ride_track.dart';
import '../services/ride_recorder.dart';

@lazySingleton
class WatchRecordingUseCase {
  const WatchRecordingUseCase({required IRideRecorder recorder})
    : _recorder = recorder;

  final IRideRecorder _recorder;

  Stream<RideTrack> watchTrack() => _recorder.watchTrack();

  Stream<RideLocationState> watchLocation() => _recorder.watchLocation();

  Stream<bool> call() => _recorder.watchRecording();
}
