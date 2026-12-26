enum VehicleStatusLoad {
  loading,
  ready,
  failure;

  bool get isReady => this == VehicleStatusLoad.ready;
}
