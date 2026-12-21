enum RideDetailStatus {
  loading,
  ready,
  failure,
  deleted;

  bool get isReady => this == RideDetailStatus.ready;
}
