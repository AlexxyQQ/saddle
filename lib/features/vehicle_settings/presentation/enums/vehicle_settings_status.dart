enum VehicleSettingsStatus {
  loading,
  empty,
  ready,
  failure;

  bool get isLoading => this == VehicleSettingsStatus.loading;

  bool get isReady => this == VehicleSettingsStatus.ready;
}
