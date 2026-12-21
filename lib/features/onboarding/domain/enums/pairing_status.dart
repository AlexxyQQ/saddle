enum PairingStatus {
  scanning,
  ready,
  pairing,
  connected,
  failure;

  bool get isSweeping => this != connected && this != failure;
}
