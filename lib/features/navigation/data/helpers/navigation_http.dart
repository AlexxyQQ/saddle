import 'package:dio/dio.dart';

import '../../../../config/constants/api/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/dio_api_client.dart';

abstract final class NavigationHttp {
  static const Duration timeout = Duration(seconds: 20);

  static IApiClient client({required String baseUrl}) => DioApiClient(
    dio: Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: timeout,
        receiveTimeout: timeout,
        sendTimeout: timeout,
        headers: {
          ...ApiConstants.defaultHeaders,
          'User-Agent': ApiConstants.clientName,
          ApiConstants.clientIdHeader: ApiConstants.clientId,
        },
      ),
    ),
  );
}
