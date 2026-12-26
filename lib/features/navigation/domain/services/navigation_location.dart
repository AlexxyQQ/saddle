import '../../../analytics/domain/entities/geo_fix.dart';

abstract interface class INavigationLocation {
  Stream<GeoFix> watchFixes();

  Stream<void> watchReopen();

  Future<GeoFix?> current();
}
