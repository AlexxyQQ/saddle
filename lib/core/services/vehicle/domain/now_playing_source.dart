import 'entities/now_playing.dart';

abstract interface class INowPlayingSource {
  Stream<NowPlaying?> watch();
}
