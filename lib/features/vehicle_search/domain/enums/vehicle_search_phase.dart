enum VehicleSearchPhase {
  off,
  idle,
  paused,
  searching,
  connected;

  bool get runsService => this == searching || this == connected;

  bool get isConnected => this == connected;
}
