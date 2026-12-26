import 'package:injectable/injectable.dart';

import '../../../../../core/network/api_client.dart';
import '../../../domain/entities/geo_point.dart';
import '../../helpers/request_pacer.dart';
import '../../models/valhalla_route_model.dart';
import 'routing_remote_data_source.dart';
import 'valhalla.dart';

@LazySingleton(as: IRoutingRemoteDataSource)
class ValhallaRoutingDataSource implements IRoutingRemoteDataSource {
  ValhallaRoutingDataSource({
    @Named(Valhalla.client) required IApiClient client,
    @ignoreParam RequestPacer? pacer,
  }) : _client = client,
       _pacer = pacer ?? RequestPacer(gap: Valhalla.gap);

  final IApiClient _client;
  final RequestPacer _pacer;

  @override
  Future<ValhallaRouteModel> route({
    required GeoPoint from,
    required GeoPoint to,
  }) async {
    await _pacer.pace();
    return _client.post(
      Valhalla.routePath,
      body: {
        'locations': [_location(from), _location(to)],
        'costing': Valhalla.costing,
        'directions_options': {
          'units': Valhalla.units,
          'language': Valhalla.language,
        },
      },
      decode: (json) => ValhallaRouteModel.fromResponse(Decoders.object(json)),
    );
  }

  Map<String, Object> _location(GeoPoint point) => {
    'lat': Valhalla.coordinate(value: point.latitude),
    'lon': Valhalla.coordinate(value: point.longitude),
    'type': 'break',
  };
}
