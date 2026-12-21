abstract interface class IDriveAutoBackup {
  void start();

  Future<void> stop();
}
