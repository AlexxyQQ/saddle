enum CareViewStatus {
  loading,
  ready,
  failure;

  bool get isReady => this == CareViewStatus.ready;
}
