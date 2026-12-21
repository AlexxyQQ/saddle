import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../config/constants/api/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/dio_api_client.dart';
import 'data_sources/remote/open_meteo.dart';

@module
abstract class WeatherModule {
  @Named(OpenMeteo.client)
  @lazySingleton
  IApiClient openMeteoClient() => DioApiClient(
    dio: Dio(
      BaseOptions(
        connectTimeout: OpenMeteo.timeout,
        receiveTimeout: OpenMeteo.timeout,
        headers: Map.of(ApiConstants.defaultHeaders),
      ),
    ),
  );
}
