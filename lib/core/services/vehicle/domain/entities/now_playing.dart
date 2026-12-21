import 'package:freezed_annotation/freezed_annotation.dart';

part 'now_playing.freezed.dart';

@freezed
abstract class NowPlaying with _$NowPlaying {
  const NowPlaying._();

  const factory NowPlaying({
    required String title,
    @Default('') String artist,
    @Default(false) bool playing,
  }) = _NowPlaying;

  bool get shown => playing && title.trim().isNotEmpty;
}
