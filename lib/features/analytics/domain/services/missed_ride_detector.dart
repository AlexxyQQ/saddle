abstract interface class IMissedRideDetector {
  void start();

  Future<void> stop();
}
