import '../../../domain/entities/geo_point.dart';
import '../../models/valhalla_route_model.dart';

abstract interface class IRoutingRemoteDataSource {
  Future<ValhallaRouteModel> route({
    required GeoPoint from,
    required GeoPoint to,
  });
}
