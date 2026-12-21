enum DashboardNavigationStatus {
  loading,
  idle,
  active,
  failure;

  bool get isLoading => this == DashboardNavigationStatus.loading;

  bool get isVisible => this != DashboardNavigationStatus.idle;

  bool get canRetry => this == DashboardNavigationStatus.failure;
}
