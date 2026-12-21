enum ClusterHotspotTone {
  granted,
  pending,
  unavailable;

  bool get isActionable => this == pending;
}
