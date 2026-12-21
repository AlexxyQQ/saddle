enum AnalyticsViewStatus {
  loading,
  ready,
  failure;

  bool get isReady => this == AnalyticsViewStatus.ready;
}
