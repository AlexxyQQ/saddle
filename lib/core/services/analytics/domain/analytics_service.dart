abstract interface class IAnalyticsService {
  Future<void> initialize();

  String trackAction({
    required String name,
    Map<String, Object?> parameters = const {},
  });

  void trackScreen({required String name});

  void trackError({
    required String source,
    required Object error,
    String? correlationId,
    bool fatal = false,
  });

  Future<void> identify({required String userId});

  Future<void> clearIdentity();

  Future<void> flush();

  Future<void> dispose();
}
