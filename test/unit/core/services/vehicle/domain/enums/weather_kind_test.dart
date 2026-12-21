import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/enums/weather_kind.dart';

void main() {
  test('WMO codes map to kinds', () {
    expect(WeatherKind.fromWmo(code: 0, isDay: true), WeatherKind.clear);
    expect(WeatherKind.fromWmo(code: 1, isDay: false), WeatherKind.clearNight);
    expect(WeatherKind.fromWmo(code: 3, isDay: true), WeatherKind.cloudy);
    expect(WeatherKind.fromWmo(code: 81, isDay: true), WeatherKind.rain);
    expect(WeatherKind.fromWmo(code: 55, isDay: true), WeatherKind.rain);
    expect(WeatherKind.fromWmo(code: 73, isDay: true), WeatherKind.snow);
    expect(WeatherKind.fromWmo(code: 86, isDay: true), WeatherKind.snow);
    expect(
      WeatherKind.fromWmo(code: 95, isDay: true),
      WeatherKind.thunderstorm,
    );
    expect(WeatherKind.fromWmo(code: 99, isDay: true), WeatherKind.hail);
    expect(WeatherKind.fromWmo(code: 45, isDay: false), WeatherKind.fog);
    expect(WeatherKind.fromWmo(code: 7, isDay: true), WeatherKind.cloudy);
  });

  test('weather icons per family', () {
    expect(WeatherKind.clearNight.iconId(model: VehicleModel.ntorqU812), 11);
    expect(WeatherKind.hail.iconId(model: VehicleModel.ntorqU812), 16);
    expect(
      WeatherKind.clearNight.iconId(model: VehicleModel.ntorqU577Premium),
      2,
    );
    expect(WeatherKind.fog.iconId(model: VehicleModel.ntorqU577Premium), 9);
  });

  test('descriptions fit the 13 character display text', () {
    expect(WeatherKind.clear.description, 'Sunny');
    expect(WeatherKind.clearNight.description, 'Clear');
    expect(WeatherKind.hail.description, 'Hailstorm');
    expect(WeatherKind.thunderstorm.description, 'Thunderstorm');
    for (final kind in WeatherKind.values) {
      expect(kind.description.length, lessThanOrEqualTo(13), reason: kind.name);
    }
  });
}
