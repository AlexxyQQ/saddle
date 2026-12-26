import 'package:injectable/injectable.dart';

import '../../../config/constants/api/api_constants.dart';
import '../../../core/network/api_client.dart';
import 'data_sources/remote/photon.dart';
import 'data_sources/remote/valhalla.dart';
import 'helpers/navigation_http.dart';

@module
abstract class NavigationModule {
  @Named(Valhalla.client)
  @lazySingleton
  IApiClient valhallaClient() =>
      NavigationHttp.client(baseUrl: ApiConstants.valhallaBaseUrl);

  @Named(Photon.client)
  @lazySingleton
  IApiClient photonClient() =>
      NavigationHttp.client(baseUrl: ApiConstants.photonBaseUrl);
}
