import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/platform_now_playing_source.dart';
import 'package:saddle/core/services/vehicle/domain/entities/now_playing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = EventChannel(PlatformNowPlayingSource.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockStreamHandler(channel, null);
  });

  void emit(List<Object?> events) => messenger.setMockStreamHandler(
    channel,
    MockStreamHandler.inline(
      onListen: (arguments, sink) {
        for (final event in events) {
          sink.success(event);
        }
        sink.endOfStream();
      },
    ),
  );

  test('reads the native track events', () async {
    emit([
      {'title': ' Hello ', 'artist': 'Adele', 'playing': true},
      {'title': 'Hello', 'playing': false},
      null,
    ]);
    expect(await PlatformNowPlayingSource().watch().toList(), [
      const NowPlaying(title: 'Hello', artist: 'Adele', playing: true),
      const NowPlaying(title: 'Hello'),
      null,
    ]);
  });

  test('iOS listens to the same channel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    emit([
      {'title': 'Hello', 'artist': 'Adele', 'playing': true},
    ]);
    expect(await PlatformNowPlayingSource().watch().toList(), [
      const NowPlaying(title: 'Hello', artist: 'Adele', playing: true),
    ]);
  });

  test('a platform error reads as nothing playing', () async {
    messenger.setMockStreamHandler(
      channel,
      MockStreamHandler.inline(
        onListen: (arguments, sink) => sink
          ..error(code: 'x')
          ..endOfStream(),
      ),
    );
    expect(await PlatformNowPlayingSource().watch().toList(), [null]);
  });

  test('other platforms report nothing', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(await PlatformNowPlayingSource().watch().isEmpty, isTrue);
  });

  test('an event without a title is nothing playing', () {
    expect(PlatformNowPlayingSource.parse(raw: {'title': '  '}), isNull);
    expect(PlatformNowPlayingSource.parse(raw: 'Hello'), isNull);
  });

  test('reads album, progress, duration and clamped volume', () {
    expect(
      PlatformNowPlayingSource.parse(
        raw: {
          'title': 'Hello',
          'artist': 'Adele',
          'album': ' 25 ',
          'playing': true,
          'positionMs': 65000,
          'durationMs': 295000,
          'volumePercent': 140,
        },
      ),
      const NowPlaying(
        title: 'Hello',
        artist: 'Adele',
        album: '25',
        playing: true,
        position: Duration(seconds: 65),
        total: Duration(seconds: 295),
        volumePercent: 100,
      ),
    );
    expect(
      PlatformNowPlayingSource.parse(
        raw: {
          'title': 'Hello',
          'positionMs': -5,
          'durationMs': -1,
          'volumePercent': -10,
        },
      ),
      const NowPlaying(title: 'Hello', volumePercent: 0),
    );
  });
}
