import 'analytics_identity.dart';

abstract interface class IAnalyticsIdentityStore {
  Future<AnalyticsIdentity?> read();
  Future<void> write({required AnalyticsIdentity identity});
}
