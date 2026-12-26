import 'package:injectable/injectable.dart';

import '../entities/geo_point.dart';
import '../services/navigation_location.dart';

@lazySingleton
class GetCurrentPositionUseCase {
  const GetCurrentPositionUseCase({required INavigationLocation location})
    : _location = location;

  final INavigationLocation _location;

  Future<GeoPoint?> call() async {
    final fix = await _location.current();
    return fix == null
        ? null
        : GeoPoint(latitude: fix.latitude, longitude: fix.longitude);
  }
}
