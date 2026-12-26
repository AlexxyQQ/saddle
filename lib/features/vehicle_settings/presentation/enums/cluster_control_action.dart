enum ClusterControlAction {
  none,
  finding,
  brightness,
  cutoff;

  bool get busy => this != none;
}
