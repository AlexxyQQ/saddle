abstract interface class IMessageSession {
  void start();

  Future<void> stop();
}
