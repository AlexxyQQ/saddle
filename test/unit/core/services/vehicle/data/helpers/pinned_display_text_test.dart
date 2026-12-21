import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/pinned_display_text.dart';
import 'package:saddle/core/services/vehicle/domain/entities/now_playing.dart';
import 'package:saddle/core/services/vehicle/domain/enums/display_pin.dart';
import 'package:saddle/core/services/vehicle/domain/enums/display_token.dart';

void main() {
  const values = {
    DisplayToken.range: '180',
    DisplayToken.time: '9 05 PM',
    DisplayToken.trip: '36',
    DisplayToken.odo: '12450',
    DisplayToken.temp: '24C',
    DisplayToken.weather: 'Rain, light',
  };

  String? text(
    DisplayPin pin, {
    Map<DisplayToken, String?> from = values,
    NowPlaying? track,
  }) => PinnedDisplayText.of(pin: pin, values: from, track: track, page: 0);

  test('formats each pinned value for the cluster', () {
    expect(text(DisplayPin.range), '180 km');
    expect(text(DisplayPin.clock), '9 05 PM');
    expect(text(DisplayPin.trip), 'Trip 36 km');
    expect(text(DisplayPin.odometer), 'ODO 12450 km');
    expect(text(DisplayPin.weather), '24C Rain light');
    expect(
      text(DisplayPin.music, track: const NowPlaying(title: 'Sky')),
      'Sky',
    );
  });

  test('off and values not yet known pin nothing', () {
    expect(text(DisplayPin.off), isNull);
    for (final pin in DisplayPin.values) {
      expect(text(pin, from: const {}), isNull, reason: pin.name);
    }
  });
}
