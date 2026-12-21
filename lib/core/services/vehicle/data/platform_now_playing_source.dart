import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../logger/data/app_logger.dart';
import '../domain/entities/now_playing.dart';
import '../domain/now_playing_source.dart';

@LazySingleton(as: INowPlayingSource)
class PlatformNowPlayingSource implements INowPlayingSource {
  PlatformNowPlayingSource({
    @ignoreParam EventChannel channel = const EventChannel(channelName),
  }) : _channel = channel;

  static const String channelName = 'saddle/now_playing';
  static const String logName = 'NowPlaying';

  final EventChannel _channel;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Stream<NowPlaying?> watch() {
    if (!_supported) {
      return const Stream.empty();
    }
    return _channel.receiveBroadcastStream().transform(
      StreamTransformer<Object?, NowPlaying?>.fromHandlers(
        handleData: (raw, sink) => sink.add(parse(raw: raw)),
        handleError: (error, stack, sink) {
          AppLogger.warning(
            'Now playing unavailable',
            error: error,
            stackTrace: stack,
            name: logName,
          );
          sink.add(null);
        },
      ),
    );
  }

  static NowPlaying? parse({required Object? raw}) {
    if (raw is! Map<Object?, Object?>) {
      return null;
    }
    final title = raw['title'];
    if (title is! String || title.trim().isEmpty) {
      return null;
    }
    final artist = raw['artist'];
    return NowPlaying(
      title: title.trim(),
      artist: artist is String ? artist.trim() : '',
      playing: raw['playing'] == true,
    );
  }
}
