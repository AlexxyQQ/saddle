import 'package:latlong2/latlong.dart';

import '../../domain/entities/geo_point.dart';

extension GeoPointMap on GeoPoint {
  LatLng get latLng => LatLng(latitude, longitude);
}
