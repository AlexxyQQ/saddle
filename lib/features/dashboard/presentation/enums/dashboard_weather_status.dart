enum DashboardWeatherStatus {
  loading,
  ready,
  empty,
  failure;

  bool get isLoading => this == DashboardWeatherStatus.loading;

  bool get canRetry =>
      this == DashboardWeatherStatus.failure ||
      this == DashboardWeatherStatus.empty;
}
