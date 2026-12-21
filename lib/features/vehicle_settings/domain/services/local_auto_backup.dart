abstract interface class ILocalAutoBackup {
  void start();

  Future<void> stop();
}
