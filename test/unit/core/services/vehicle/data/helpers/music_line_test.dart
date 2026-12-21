import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/frame_builder.dart';
import 'package:saddle/core/services/vehicle/data/helpers/music_line.dart';
import 'package:saddle/core/services/vehicle/domain/entities/now_playing.dart';

void main() {
  const width = FrameBuilder.textMax;

  List<String> pages(String title, [String artist = '']) => MusicLine.pages(
    track: NowPlaying(title: title, artist: artist, playing: true),
    width: width,
  );

  test('a track and artist that fit share one line', () {
    expect(pages('Hello', 'Adele'), ['Hello  Adele']);
  });

  test('a track without an artist shows the title alone', () {
    expect(pages('Hello'), ['Hello']);
  });

  test('a long track pages the title, then the artist', () {
    expect(pages('Blinding Lights', 'The Weeknd'), [
      'Blinding Lights',
      'The Weeknd',
    ]);
  });

  test('pages break between words and never pass the width', () {
    final all = pages('Bohemian Rhapsody Remastered 2011', 'Queen');
    expect(all, ['Bohemian Rhapsody', 'Remastered 2011', 'Queen']);
    expect(all.every((page) => page.length <= width), isTrue);
  });

  test('a word longer than the line is split', () {
    expect(MusicLine.wrap(text: 'Supercalifragilistic', width: 8), [
      'Supercal',
      'ifragili',
      'stic',
    ]);
  });

  test('punctuation the display cannot show is dropped or spaced', () {
    expect(pages("Don't Stop (Live)", 'Fleetwood Mac'), [
      'Dont Stop Live',
      'Fleetwood Mac',
    ]);
  });

  test('accented letters are folded to plain ones', () {
    expect(MusicLine.clean(value: 'Beyoncé Ñandú'), 'Beyonce Nandu');
  });

  test('the page index cycles through every page', () {
    const track = NowPlaying(
      title: 'Blinding Lights',
      artist: 'The Weeknd',
      playing: true,
    );
    String page(int index) =>
        MusicLine.page(track: track, width: width, index: index);
    expect(
      [page(0), page(1), page(2)],
      ['Blinding Lights', 'The Weeknd', 'Blinding Lights'],
    );
  });

  test('a title with nothing displayable gives an empty line', () {
    expect(
      MusicLine.page(
        track: const NowPlaying(title: '♪♪', playing: true),
        width: width,
        index: 3,
      ),
      '',
    );
  });
}
