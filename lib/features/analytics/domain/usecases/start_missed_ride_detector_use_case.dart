import 'package:injectable/injectable.dart';

import '../services/missed_ride_detector.dart';

@lazySingleton
class StartMissedRideDetectorUseCase {
  const StartMissedRideDetectorUseCase({required IMissedRideDetector detector})
    : _detector = detector;

  final IMissedRideDetector _detector;

  void call() => _detector.start();
}
