import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/music_frames.dart';
import 'package:saddle/core/services/vehicle/data/helpers/native_music_sync.dart';
import 'package:saddle/core/services/vehicle/domain/entities/now_playing.dart';
import 'package:saddle/core/services/vehicle/domain/enums/music_playback.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  final start = DateTime(2026, 11, 4, 10);

  test(
    'sends title, artist and playback once and throttles progress updates',
    () {
      final sync = NativeMusicSync();
      const track = NowPlaying(
        title: 'Hello',
        artist: 'Adele',
        playing: true,
        position: Duration(seconds: 10),
        total: Duration(seconds: 200),
        volumePercent: 50,
      );

      final first = sync.frames(
        model: VehicleModel.ntorqU577Premium,
        media: track,
        observedAt: start,
        now: start,
        artist: true,
      );
      expect(first, [
        MusicFrames.title(model: VehicleModel.ntorqU577Premium, value: 'Hello'),
        MusicFrames.artist(
          model: VehicleModel.ntorqU577Premium,
          value: 'Adele',
        ),
        MusicFrames.playback(
          model: VehicleModel.ntorqU577Premium,
          state: MusicPlayback.playing,
          volumePercent: 50,
          position: const Duration(seconds: 10),
          total: const Duration(seconds: 200),
        ),
      ]);
      expect(sync.showing, isTrue);

      expect(
        sync.frames(
          model: VehicleModel.ntorqU577Premium,
          media: track,
          observedAt: start,
          now: start.add(const Duration(seconds: 4)),
          artist: true,
        ),
        isEmpty,
      );

      final progress = sync.frames(
        model: VehicleModel.ntorqU577Premium,
        media: track,
        observedAt: start,
        now: start.add(NativeMusicSync.progressEvery),
        artist: true,
      );
      expect(progress, [
        MusicFrames.playback(
          model: VehicleModel.ntorqU577Premium,
          state: MusicPlayback.playing,
          volumePercent: 50,
          position: const Duration(seconds: 15),
          total: const Duration(seconds: 200),
        ),
      ]);
    },
  );

  test('skips artist when disabled and sends album on Apache RTR 310', () {
    final sync = NativeMusicSync();
    const track = NowPlaying(
      title: 'Hello',
      artist: 'Adele',
      album: '25',
      playing: true,
      volumePercent: 75,
    );
    final frames = sync.frames(
      model: VehicleModel.apacheRtr310,
      media: track,
      observedAt: start,
      now: start,
      artist: false,
    );
    expect(frames, [
      MusicFrames.title(model: VehicleModel.apacheRtr310, value: 'Hello'),
      MusicFrames.album(model: VehicleModel.apacheRtr310, value: '25'),
      MusicFrames.playback(
        model: VehicleModel.apacheRtr310,
        state: MusicPlayback.playing,
        volumePercent: 75,
      ),
    ]);
  });

  test(
    'emits stopped once when media clears and ignores unsupported models',
    () {
      final sync = NativeMusicSync();
      const track = NowPlaying(
        title: 'Hello',
        artist: 'Adele',
        playing: true,
        volumePercent: 40,
      );
      sync.frames(
        model: VehicleModel.jupiterU279,
        media: track,
        observedAt: start,
        now: start,
        artist: true,
      );
      expect(
        sync.frames(
          model: VehicleModel.jupiterU279,
          media: null,
          observedAt: start,
          now: start,
          artist: true,
        ),
        [
          MusicFrames.playback(
            model: VehicleModel.jupiterU279,
            state: MusicPlayback.stopped,
            volumePercent: 40,
          ),
        ],
      );
      expect(sync.showing, isFalse);
      expect(
        sync.frames(
          model: VehicleModel.jupiterU279,
          media: null,
          observedAt: start,
          now: start,
          artist: true,
        ),
        isEmpty,
      );
      expect(
        sync.frames(
          model: VehicleModel.raider,
          media: track,
          observedAt: start,
          now: start,
          artist: true,
        ),
        isEmpty,
      );
    },
  );
}
