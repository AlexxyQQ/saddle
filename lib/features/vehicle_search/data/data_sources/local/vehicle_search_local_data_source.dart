abstract interface class IVehicleSearchLocalDataSource {
  bool readEnabled();

  Stream<bool> watchEnabled();

  Future<void> saveEnabled({required bool enabled});

  Future<void> dispose();
}
