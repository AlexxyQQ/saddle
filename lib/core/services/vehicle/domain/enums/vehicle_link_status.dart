enum VehicleLinkStatus {
  disconnected,
  connecting,
  connected;

  bool get isConnected => this == VehicleLinkStatus.connected;
}
