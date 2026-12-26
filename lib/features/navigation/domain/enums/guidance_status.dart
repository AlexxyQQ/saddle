enum GuidanceStatus {
  idle,
  acquiring,
  guiding,
  rerouting,
  noData,
  gpsLost,
  arrived;

  bool get isActive => this != idle && this != arrived;

  bool get isTrouble => this == noData || this == gpsLost;
}
