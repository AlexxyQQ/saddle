import 'package:freezed_annotation/freezed_annotation.dart';

part 'now_playing.freezed.dart';

@freezed
abstract class NowPlaying with _$NowPlaying {
  const NowPlaying._();

  const factory NowPlaying({
    required String title,
    @Default('') String artist,
    @Default('') String album,
    @Default(false) bool playing,
    @Default(Duration.zero) Duration position,
    @Default(Duration.zero) Duration total,
    int? volumePercent,
  }) = _NowPlaying;

  bool get shown => playing && title.trim().isNotEmpty;

  bool sameText({required NowPlaying? other}) =>
      other != null &&
      other.title == title &&
      other.artist == artist &&
      other.playing == playing;
}
