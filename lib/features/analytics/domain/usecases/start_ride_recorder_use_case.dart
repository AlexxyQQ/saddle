import 'package:injectable/injectable.dart';

import '../services/ride_recorder.dart';

@lazySingleton
class StartRideRecorderUseCase {
  const StartRideRecorderUseCase({required IRideRecorder recorder})
    : _recorder = recorder;

  final IRideRecorder _recorder;

  void call() => _recorder.start();
}
