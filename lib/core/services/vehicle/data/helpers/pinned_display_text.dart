import '../../domain/entities/now_playing.dart';
import '../../domain/enums/display_pin.dart';
import '../../domain/enums/display_token.dart';
import 'frame_builder.dart';
import 'music_line.dart';
import 'text_frames.dart';

abstract final class PinnedDisplayText {
  static String? of({
    required DisplayPin pin,
    required Map<DisplayToken, String?> values,
    required NowPlaying? track,
    required int page,
  }) {
    String? value(DisplayToken token) {
      final found = values[token]?.trim();
      return found == null || found.isEmpty ? null : found;
    }

    final range = value(DisplayToken.range);
    final trip = value(DisplayToken.trip);
    final odometer = value(DisplayToken.odo);
    final text = switch (pin) {
      DisplayPin.off => null,
      DisplayPin.range => range == null ? null : '$range km',
      DisplayPin.clock => value(DisplayToken.time),
      DisplayPin.trip => trip == null ? null : 'Trip $trip km',
      DisplayPin.odometer => odometer == null ? null : 'ODO $odometer km',
      DisplayPin.weather => [
        ?value(DisplayToken.temp),
        ?value(DisplayToken.weather),
      ].join(' '),
      DisplayPin.music =>
        track == null
            ? null
            : MusicLine.page(
                track: track,
                width: FrameBuilder.textMax,
                index: page,
              ),
    };
    if (text == null) {
      return null;
    }
    final shown = TextFrames.displayText(
      value: TextFrames.plainText(value: text),
    );
    return shown.isEmpty ? null : shown;
  }
}
