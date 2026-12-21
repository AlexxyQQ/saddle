import '../../domain/entities/now_playing.dart';
import 'text_frames.dart';

abstract final class MusicLine {
  static const String separator = '  ';
  static final RegExp _apostrophes = RegExp('[\'`‘’]');
  static const Map<String, String> _folded = {
    'a': 'àáâãäåā',
    'c': 'çćč',
    'e': 'èéêëēė',
    'i': 'ìíîïī',
    'n': 'ñń',
    'o': 'òóôõöøō',
    's': 'śš',
    'u': 'ùúûüū',
    'y': 'ýÿ',
    'z': 'źżž',
  };

  static String clean({required String value}) {
    final buffer = StringBuffer();
    for (final char in value.replaceAll(_apostrophes, '').split('')) {
      buffer.write(_fold(char: char));
    }
    return TextFrames.plainText(value: buffer.toString());
  }

  static String _fold({required String char}) {
    final lower = char.toLowerCase();
    for (final entry in _folded.entries) {
      if (entry.value.contains(lower)) {
        return char == lower ? entry.key : entry.key.toUpperCase();
      }
    }
    return char;
  }

  static List<String> pages({required NowPlaying track, required int width}) {
    final title = clean(value: track.title);
    final artist = clean(value: track.artist);
    final whole = artist.isEmpty || title.isEmpty
        ? '$title$artist'
        : '$title$separator$artist';
    if (whole.length <= width) {
      return whole.isEmpty ? const [] : [whole];
    }
    return [
      ...wrap(text: title, width: width),
      ...wrap(text: artist, width: width),
    ];
  }

  static String page({
    required NowPlaying track,
    required int width,
    required int index,
  }) {
    final all = pages(track: track, width: width);
    return all.isEmpty ? '' : all[index % all.length];
  }

  static List<String> wrap({required String text, required int width}) {
    final out = <String>[];
    var line = '';
    for (final word in text.split(' ')) {
      var rest = word;
      while (rest.length > width) {
        if (line.isNotEmpty) {
          out.add(line);
          line = '';
        }
        out.add(rest.substring(0, width));
        rest = rest.substring(width);
      }
      if (rest.isEmpty) {
        continue;
      }
      if (line.isEmpty) {
        line = rest;
      } else if (line.length + 1 + rest.length <= width) {
        line = '$line $rest';
      } else {
        out.add(line);
        line = rest;
      }
    }
    if (line.isNotEmpty) {
      out.add(line);
    }
    return out;
  }
}
