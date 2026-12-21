abstract interface class IRideSettingsDataSource {
  bool recordRides();

  Future<void> setRecordRides({required bool enabled});
}
