enum RideLocationState {
  off,
  acquiring,
  fixed,
  lost,
  denied;

  bool get recorded => this == RideLocationState.fixed;
}
