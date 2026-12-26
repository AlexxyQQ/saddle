import '../../domain/entities/now_playing.dart';
import '../../domain/enums/music_playback.dart';
import '../../domain/enums/vehicle_model.dart';
import 'music_frames.dart';

class NativeMusicSync {
  static const Duration progressEvery = Duration(seconds: 5);

  String? _title;
  String? _artist;
  String? _album;
  MusicPlayback? _state;
  int? _volume;
  DateTime? _progressAt;
  bool _showing = false;

  bool get showing => _showing;

  void reset() {
    _title = null;
    _artist = null;
    _album = null;
    _state = null;
    _volume = null;
    _progressAt = null;
    _showing = false;
  }

  List<List<int>> frames({
    required VehicleModel model,
    required NowPlaying? media,
    required DateTime observedAt,
    required DateTime now,
    required bool artist,
    bool force = false,
  }) {
    if (!model.capabilities.musicLayout.supported) {
      reset();
      return const [];
    }
    if (media == null || media.title.trim().isEmpty) {
      return _stop(model: model);
    }
    final state = media.playing ? MusicPlayback.playing : MusicPlayback.paused;
    final volume = media.volumePercent ?? 0;
    final progressDue =
        media.playing &&
        _progressAt != null &&
        now.difference(_progressAt!) >= progressEvery;
    final titleChanged = force || media.title != _title;
    final artistChanged = force || media.artist != _artist;
    final albumChanged = force || media.album != _album;
    final out = <List<int>>[
      if (titleChanged) ?MusicFrames.title(model: model, value: media.title),
      if (artist && (titleChanged || artistChanged))
        ?MusicFrames.artist(model: model, value: media.artist),
      if (model == VehicleModel.apacheRtr310 &&
          (titleChanged || albumChanged) &&
          media.album.trim().isNotEmpty)
        ?MusicFrames.album(model: model, value: media.album),
    ];
    if (titleChanged ||
        state != _state ||
        volume != _volume ||
        progressDue ||
        _progressAt == null) {
      final playback = MusicFrames.playback(
        model: model,
        state: state,
        volumePercent: volume,
        position: _position(media: media, observedAt: observedAt, now: now),
        total: media.total,
      );
      if (playback != null) {
        out.add(playback);
      }
      _progressAt = now;
    }
    _title = media.title;
    _artist = media.artist;
    _album = media.album;
    _state = state;
    _volume = volume;
    _showing = true;
    return out;
  }

  Duration _position({
    required NowPlaying media,
    required DateTime observedAt,
    required DateTime now,
  }) {
    final moved = media.playing ? now.difference(observedAt) : Duration.zero;
    final at = media.position + (moved.isNegative ? Duration.zero : moved);
    return media.total > Duration.zero && at > media.total ? media.total : at;
  }

  List<List<int>> _stop({required VehicleModel model}) {
    if (!_showing) {
      return const [];
    }
    final frame = MusicFrames.playback(
      model: model,
      state: MusicPlayback.stopped,
      volumePercent: _volume ?? 0,
    );
    reset();
    return [?frame];
  }
}
