import 'package:injectable/injectable.dart';

import '../enums/location_fix.dart';
import '../services/ride_recorder.dart';

@lazySingleton
class WatchLocationFixUseCase {
  const WatchLocationFixUseCase({required IRideRecorder recorder})
    : _recorder = recorder;

  final IRideRecorder _recorder;

  Stream<LocationFix> call() => _recorder.watchLocationFix();
}
