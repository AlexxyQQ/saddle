import 'vehicle_family.dart';
import 'vehicle_model.dart';

enum WeatherKind {
  clear(description: 'Sunny'),
  clearNight(description: 'Clear'),
  cloudy(description: 'Cloudy'),
  fog(description: 'Fog'),
  rain(description: 'Rain'),
  snow(description: 'Snow'),
  thunderstorm(description: 'Thunderstorm'),
  hail(description: 'Hailstorm');

  const WeatherKind({required this.description});

  final String description;

  static WeatherKind fromWmo({required int code, required bool isDay}) =>
      switch (code) {
        0 || 1 => isDay ? WeatherKind.clear : WeatherKind.clearNight,
        2 || 3 => WeatherKind.cloudy,
        45 || 48 => WeatherKind.fog,
        (>= 51 && <= 67) || (>= 80 && <= 82) => WeatherKind.rain,
        (>= 71 && <= 77) || 85 || 86 => WeatherKind.snow,
        96 || 99 => WeatherKind.hail,
        95 => WeatherKind.thunderstorm,
        _ => WeatherKind.cloudy,
      };

  int iconId({required VehicleModel model}) => switch (model.family) {
    VehicleFamily.jupiter => switch (this) {
      WeatherKind.cloudy => 1,
      WeatherKind.clear => 2,
      WeatherKind.thunderstorm => 3,
      WeatherKind.snow => 4,
      WeatherKind.rain => 5,
      WeatherKind.fog => 9,
      WeatherKind.clearNight => 11,
      WeatherKind.hail => 16,
    },
    _ => switch (this) {
      WeatherKind.cloudy => 1,
      WeatherKind.clear || WeatherKind.clearNight => 2,
      WeatherKind.thunderstorm || WeatherKind.hail => 3,
      WeatherKind.snow => 4,
      WeatherKind.rain => 5,
      WeatherKind.fog => 9,
    },
  };
}
