enum PagedStatus {
  initial,
  loadingFirst,
  refreshing,
  loadingMore,
  idle;

  bool get isBusy => this != idle && this != initial;
}
