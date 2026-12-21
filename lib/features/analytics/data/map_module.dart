import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../config/constants/api/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/dio_api_client.dart';
import 'data_sources/remote/open_free_map.dart';

@module
abstract class MapModule {
  @Named(OpenFreeMap.client)
  @lazySingleton
  IApiClient openFreeMapClient() => DioApiClient(
    dio: Dio(
      BaseOptions(
        connectTimeout: OpenFreeMap.timeout,
        receiveTimeout: OpenFreeMap.timeout,
        headers: Map.of(ApiConstants.defaultHeaders),
      ),
    ),
  );
}
