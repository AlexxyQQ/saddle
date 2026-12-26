import 'package:injectable/injectable.dart';

import '../../../analytics/data/data_sources/remote/ride_place_data_source.dart';
import '../../../analytics/domain/entities/geo_fix.dart';
import '../../domain/services/navigation_location.dart';

@LazySingleton(as: INavigationLocation)
class RideNavigationLocation implements INavigationLocation {
  const RideNavigationLocation({required IRidePlaceDataSource places})
    : _places = places;

  final IRidePlaceDataSource _places;

  @override
  Stream<GeoFix> watchFixes() => _places.watchFixes();

  @override
  Stream<void> watchReopen() => _places.watchSignals().map((_) {});

  @override
  Future<GeoFix?> current() => _places.currentFix();
}
