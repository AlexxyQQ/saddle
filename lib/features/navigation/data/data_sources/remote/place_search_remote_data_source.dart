import '../../models/place_model.dart';

abstract interface class IPlaceSearchRemoteDataSource {
  Future<List<PlaceModel>> search({
    required String query,
    required String languageCode,
  });
}
