abstract final class ApiConstants {
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  static const Map<String, String> defaultHeaders = {
    'Accept': 'application/json',
  };

  static const String valhallaBaseUrl = 'https://valhalla1.openstreetmap.de';
  static const String photonBaseUrl = 'https://photon.komoot.io';
  static const String clientName = 'Saddle';
  static const String clientIdHeader = 'X-Client-Id';
  static const String clientId = 'saddle';

  static const String refreshTokenPath = 'auth/refresh';

  static const String refreshRequestField = 'refresh_token';
  static const String accessTokenField = 'access_token';
  static const String refreshTokenField = 'refresh_token';
}
