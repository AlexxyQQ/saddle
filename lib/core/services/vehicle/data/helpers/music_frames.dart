import '../../domain/enums/music_layout.dart';
import '../../domain/enums/music_playback.dart';
import '../../domain/enums/vehicle_model.dart';
import 'frame_builder.dart';
import 'frame_checksum.dart';
import 'frame_ids.dart';
import 'text_frames.dart';

abstract final class MusicFrames {
  static const int maxChars = 16;
  static const int maxVolume = 100;
  static const int _timedStop = 0xFE;
  static const int _timedFlag = 1;

  static List<int>? title({
    required VehicleModel model,
    required String value,
  }) => _text(model: model, did: FrameIds.song, value: value);

  static List<int>? artist({
    required VehicleModel model,
    required String value,
  }) => _text(model: model, did: FrameIds.artist, value: value);

  static List<int>? album({
    required VehicleModel model,
    required String value,
  }) => _text(model: model, did: FrameIds.album, value: value);

  static List<int>? playback({
    required VehicleModel model,
    required MusicPlayback state,
    required int volumePercent,
    Duration position = Duration.zero,
    Duration total = Duration.zero,
  }) {
    final volume = volumePercent.clamp(0, maxVolume);
    final payload = switch (model.capabilities.musicLayout) {
      MusicLayout.none => null,
      MusicLayout.standard => [
        0,
        switch (state) {
          MusicPlayback.playing => 0,
          MusicPlayback.paused => 1,
          MusicPlayback.stopped => 4,
        },
        0,
        0,
        0,
        volume,
      ],
      MusicLayout.timed => [
        0,
        switch (state) {
          MusicPlayback.playing => 0,
          MusicPlayback.paused => 1,
          MusicPlayback.stopped => _timedStop,
        },
        _timedFlag,
        position.inMinutes.clamp(0, 255),
        position.inSeconds.remainder(60),
        volume,
        0,
        0,
        0,
        0,
        total.inMinutes.clamp(0, 255),
        total.inSeconds.remainder(60),
      ],
    };
    return payload == null
        ? null
        : FrameChecksum.apply(
            frame: FrameBuilder.frame(
              start: FrameIds.start,
              did: FrameIds.playState,
              payload: payload,
            ),
          );
  }

  static List<int>? _text({
    required VehicleModel model,
    required int did,
    required String value,
  }) {
    if (!model.capabilities.musicLayout.supported) {
      return null;
    }
    final shown = TextFrames.displayText(value: value);
    return FrameChecksum.apply(
      frame: FrameBuilder.frame(
        start: FrameIds.start,
        did: did,
        payload:
            (shown.length > maxChars ? shown.substring(0, maxChars) : shown)
                .codeUnits,
      ),
    );
  }
}
