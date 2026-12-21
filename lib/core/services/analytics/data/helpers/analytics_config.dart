final class AnalyticsConfig {
  const AnalyticsConfig({
    required this.enabled,
    this.batchSize = 20,
    this.flushInterval = const Duration(seconds: 30),
    this.maxQueueSize = 500,
    this.maxAttempts = 10,
  }) : assert(batchSize > 0),
       assert(maxQueueSize > 0),
       assert(maxAttempts > 0);

  final bool enabled;

  final int batchSize;

  final Duration flushInterval;

  final int maxQueueSize;

  final int maxAttempts;
}
