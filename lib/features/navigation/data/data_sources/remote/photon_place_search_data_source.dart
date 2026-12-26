import 'package:injectable/injectable.dart';

import '../../../../../core/network/api_client.dart';
import '../../helpers/photon_parser.dart';
import '../../helpers/request_pacer.dart';
import '../../models/place_model.dart';
import 'photon.dart';
import 'place_search_remote_data_source.dart';

@LazySingleton(as: IPlaceSearchRemoteDataSource)
class PhotonPlaceSearchDataSource implements IPlaceSearchRemoteDataSource {
  PhotonPlaceSearchDataSource({
    @Named(Photon.client) required IApiClient client,
    @ignoreParam RequestPacer? pacer,
  }) : _client = client,
       _pacer = pacer ?? RequestPacer(gap: Photon.gap);

  final IApiClient _client;
  final RequestPacer _pacer;

  @override
  Future<List<PlaceModel>> search({
    required String query,
    required String languageCode,
  }) async {
    await _pacer.pace();
    return _client.get(
      Photon.searchPath,
      query: {
        'q': query,
        'limit': Photon.limit,
        if (Photon.languages.contains(languageCode)) 'lang': languageCode,
      },
      decode: (json) => PhotonParser.places(Decoders.object(json)),
    );
  }
}
