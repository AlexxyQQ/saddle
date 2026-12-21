abstract final class OpenMeteo {
  static const String client = 'openMeteoClient';
  static const String forecastUrl = 'https://api.open-meteo.com/v1/forecast';
  static const String airQualityUrl =
      'https://air-quality-api.open-meteo.com/v1/air-quality';
  static const Duration timeout = Duration(seconds: 10);

  static String coordinate({required double value}) => value.toStringAsFixed(4);
}
