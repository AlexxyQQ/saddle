import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/music_frames.dart';
import 'package:saddle/core/services/vehicle/domain/enums/music_layout.dart';
import 'package:saddle/core/services/vehicle/domain/enums/music_playback.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  String hex(List<int> frame) =>
      frame.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');

  void expectChecked(List<int> frame) {
    expect(frame, hasLength(20));
    expect(frame.take(19).reduce((a, b) => a + b) % 256, 255);
    expect(frame.last, 0xFF);
  }

  group('text', () {
    test('title, artist and album use their own ids and a checksum', () {
      const model = VehicleModel.jupiterU279;
      final title = MusicFrames.title(model: model, value: 'Hello')!;
      final artist = MusicFrames.artist(model: model, value: 'Hello')!;
      final album = MusicFrames.album(model: model, value: 'Hello')!;
      expect([title[1], artist[1], album[1]], [0x62, 0x63, 0x61]);
      for (final frame in [title, artist, album]) {
        expect(frame.sublist(0, 2), [0x5B, frame[1]]);
        expect(frame.sublist(2, 7), 'Hello'.codeUnits);
        expectChecked(frame);
      }
    });

    test('long text is cut to 16 characters and odd glyphs become X', () {
      final frame = MusicFrames.title(
        model: VehicleModel.apacheRr310,
        value: 'abcdefghijklmnopqrstuvwxyz',
      )!;
      expect(String.fromCharCodes(frame.sublist(2, 18)), 'abcdefghijklmnop');
      expectChecked(frame);
      final odd = MusicFrames.artist(
        model: VehicleModel.apacheRr310,
        value: 'Né',
      )!;
      expect(String.fromCharCodes(odd.sublist(2, 4)), 'NX');
    });

    test('models without a music layout get nothing', () {
      for (final model in [
        VehicleModel.ntorqU716,
        VehicleModel.ntorqU577Base,
        VehicleModel.raider,
        VehicleModel.apacheU796,
        VehicleModel.iqubeU829,
      ]) {
        expect(model.capabilities.musicLayout, MusicLayout.none);
        expect(MusicFrames.title(model: model, value: 'x'), isNull);
        expect(MusicFrames.artist(model: model, value: 'x'), isNull);
        expect(MusicFrames.album(model: model, value: 'x'), isNull);
        expect(
          MusicFrames.playback(
            model: model,
            state: MusicPlayback.playing,
            volumePercent: 50,
          ),
          isNull,
        );
      }
    });
  });

  group('playback', () {
    test('the standard layout carries state and volume', () {
      List<int> frame(MusicPlayback state) => MusicFrames.playback(
        model: VehicleModel.jupiterU279,
        state: state,
        volumePercent: 70,
      )!;
      expect(
        hex(frame(MusicPlayback.playing)).substring(0, 23),
        '5b 60 00 00 00 00 00 46',
      );
      expect(frame(MusicPlayback.paused)[3], 1);
      expect(frame(MusicPlayback.stopped)[3], 4);
      expectChecked(frame(MusicPlayback.playing));
    });

    test('the timed layout carries position, volume and length', () {
      List<int> frame(MusicPlayback state) => MusicFrames.playback(
        model: VehicleModel.apacheRr310,
        state: state,
        volumePercent: 100,
        position: const Duration(minutes: 1, seconds: 5),
        total: const Duration(minutes: 3, seconds: 20),
      )!;
      expect(
        hex(frame(MusicPlayback.playing)).substring(0, 41),
        '5b 60 00 00 01 01 05 64 00 00 00 00 03 14',
      );
      expect(frame(MusicPlayback.paused)[3], 1);
      expect(frame(MusicPlayback.stopped)[3], 0xFE);
      expectChecked(frame(MusicPlayback.playing));
    });

    test('volume is held between 0 and 100', () {
      int volume(int percent) => MusicFrames.playback(
        model: VehicleModel.jupiterU279,
        state: MusicPlayback.playing,
        volumePercent: percent,
      )![7];
      expect(volume(-5), 0);
      expect(volume(250), 100);
    });

    test('layouts follow the observed models', () {
      expect(VehicleModel.jupiterU566.musicLayout, MusicLayout.standard);
      expect(VehicleModel.ntorqU577Premium.musicLayout, MusicLayout.timed);
      expect(VehicleModel.apacheN597.musicLayout, MusicLayout.timed);
      expect(VehicleModel.apacheRtr310.musicLayout, MusicLayout.timed);
    });
  });
}
