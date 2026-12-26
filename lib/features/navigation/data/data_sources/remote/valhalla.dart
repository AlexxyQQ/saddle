abstract final class Valhalla {
  static const String client = 'valhallaClient';
  static const String routePath = 'route';
  static const String costing = 'motor_scooter';
  static const String units = 'kilometers';
  static const String language = 'en-US';
  static const Duration gap = Duration(seconds: 1);
  static const int coordinateDecimals = 5;

  static double coordinate({required double value}) =>
      double.parse(value.toStringAsFixed(coordinateDecimals));
}
