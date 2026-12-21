import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/now_playing.dart';

void main() {
  test('only a playing track with a title is shown', () {
    expect(const NowPlaying(title: 'Hello', playing: true).shown, isTrue);
    expect(const NowPlaying(title: 'Hello').shown, isFalse);
    expect(const NowPlaying(title: ' ', playing: true).shown, isFalse);
  });
}
