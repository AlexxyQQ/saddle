import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/weather_frames.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_screen.dart';
import 'package:saddle/core/services/vehicle/domain/enums/weather_kind.dart';

void main() {
  String hex(List<int> frame) =>
      frame.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');

  test('screen switch frame', () {
    expect(
      hex(WeatherFrames.screen(screen: VehicleScreen.weather)),
      '5b 4c 00 78 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 ff',
    );
    expect(WeatherFrames.screen(screen: VehicleScreen.home)[3], 0x00);
  });

  test('weather frame is space padded', () {
    expect(
      hex(
        WeatherFrames.weather(
          model: VehicleModel.ntorqU812,
          kind: WeatherKind.rain,
          aqi: 312,
          rainPercent: 80,
          description: 'Rain',
        ),
      ),
      '5b 5d 05 01 38 50 52 61 69 6e 20 20 20 20 20 20 20 20 20 ff',
    );
  });

  test('weather frame clamps and truncates', () {
    final frame = WeatherFrames.weather(
      model: VehicleModel.ntorqU812,
      kind: WeatherKind.thunderstorm,
      aqi: 70000,
      rainPercent: 140,
      description: 'Thunderstorms nearby',
    );
    expect(frame, hasLength(20));
    expect(hex(frame.sublist(2, 6)), '03 ff ff 64');
    expect(String.fromCharCodes(frame.sublist(6, 19)), 'Thunderstorms');
  });

  test('raider weather has no rain byte', () {
    expect(
      hex(
        WeatherFrames.weather(
          model: VehicleModel.raider,
          kind: WeatherKind.rain,
          aqi: 300,
          rainPercent: 80,
          description: 'Light rain',
        ),
      ),
      '5b 5d 05 01 2c 4c 69 67 68 74 20 72 61 69 6e 20 20 20 20 ff',
    );
  });

  test('location frame', () {
    expect(
      hex(WeatherFrames.location(place: 'Indiranagar')),
      '5b 5c 49 6e 64 69 72 61 6e 61 67 61 72 00 00 00 00 00 00 ff',
    );
  });

  test('location keeps UTF-8 characters whole', () {
    final frame = WeatherFrames.location(place: 'ééééééééé');
    expect(utf8.decode(frame.sublist(2, 18)), 'éééééééé');
    expect(frame[18], 0);
  });
}
