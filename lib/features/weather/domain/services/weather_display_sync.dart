abstract interface class IWeatherDisplaySync {
  void start();

  Future<void> refresh();

  Future<void> stop();
}
