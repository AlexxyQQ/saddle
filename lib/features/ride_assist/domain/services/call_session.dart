abstract interface class ICallSession {
  void start();

  Future<void> stop();
}
