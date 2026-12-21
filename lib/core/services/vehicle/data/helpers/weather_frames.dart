import 'dart:convert';

import '../../domain/enums/vehicle_family.dart';
import '../../domain/enums/vehicle_model.dart';
import '../../domain/enums/vehicle_screen.dart';
import '../../domain/enums/weather_kind.dart';
import 'frame_builder.dart';
import 'frame_ids.dart';

abstract final class WeatherFrames {
  static const Duration interval = Duration(minutes: 15);
  static const int textMax = 13;
  static const int _space = 0x20;

  static List<int> screen({required VehicleScreen screen}) =>
      FrameBuilder.frame(
        start: FrameIds.start,
        did: FrameIds.screen,
        payload: [0, screen.id],
      );

  static List<int> weather({
    required VehicleModel model,
    required WeatherKind kind,
    required int aqi,
    required int rainPercent,
    required String description,
  }) {
    final level = aqi.clamp(0, 0xFFFF);
    final head = [kind.iconId(model: model), level >> 8, level & 0xFF];
    if (model.family == VehicleFamily.n360) {
      return FrameBuilder.frame(
        start: FrameIds.start,
        did: FrameIds.weather,
        payload: [
          ...head,
          ..._padded(value: description, max: textMax + 1),
        ],
      );
    }
    return FrameBuilder.frame(
      start: FrameIds.start,
      did: FrameIds.weather,
      payload: [
        ...head,
        rainPercent.clamp(0, 100),
        ..._padded(value: description, max: textMax),
      ],
    );
  }

  static List<int> location({required String place}) => FrameBuilder.frame(
    start: FrameIds.start,
    did: FrameIds.location,
    payload: utf8Take(value: place.trim(), max: FrameBuilder.textMax),
  );

  static List<int> utf8Take({required String value, required int max}) {
    final out = <int>[];
    for (final rune in value.runes) {
      final bytes = utf8.encode(String.fromCharCode(rune));
      if (out.length + bytes.length > max) {
        break;
      }
      out.addAll(bytes);
    }
    return out;
  }

  static List<int> _padded({required String value, required int max}) {
    final bytes = utf8Take(value: value, max: max);
    return [...bytes, ...List<int>.filled(max - bytes.length, _space)];
  }
}
