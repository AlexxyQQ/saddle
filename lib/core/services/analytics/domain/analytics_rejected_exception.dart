final class AnalyticsRejectedException implements Exception {
  const AnalyticsRejectedException({required this.statusCode});

  final int statusCode;

  @override
  String toString() => 'AnalyticsRejectedException($statusCode)';
}
