import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Set<String> _keys(Map<String, dynamic> json, [String prefix = '']) => {
  for (final entry in json.entries)
    if (entry.value is Map<String, dynamic>)
      ..._keys(entry.value as Map<String, dynamic>, '$prefix${entry.key}.')
    else
      '$prefix${entry.key}',
};

Map<String, dynamic> _load(String file) =>
    jsonDecode(File('assets/translations/$file').readAsStringSync())
        as Map<String, dynamic>;

Set<String> _placeholders(String text) =>
    RegExp(r'\{[A-Za-z_]*\}').allMatches(text).map((m) => m[0]!).toSet();

Map<String, String> _flat(Map<String, dynamic> json, [String prefix = '']) => {
  for (final entry in json.entries)
    if (entry.value is Map<String, dynamic>)
      ..._flat(entry.value as Map<String, dynamic>, '$prefix${entry.key}.')
    else
      '$prefix${entry.key}': entry.value as String,
};

void main() {
  final english = _load('en-GB.json');
  final nepali = _load('ne-NP.json');

  test('Nepali and English have identical key sets', () {
    final en = _keys(english);
    final ne = _keys(nepali);

    expect(en.difference(ne), isEmpty, reason: 'missing from ne-NP');
    expect(ne.difference(en), isEmpty, reason: 'only in ne-NP');
  });

  test('every translation keeps the placeholders of its English text', () {
    final en = _flat(english);
    final ne = _flat(nepali);
    final broken = [
      for (final key in en.keys)
        if (ne[key] != null &&
            _placeholders(
              en[key]!,
            ).difference(_placeholders(ne[key]!)).isNotEmpty)
          key,
    ];

    expect(broken, isEmpty);
  });

  test('no translation is empty', () {
    expect(_flat(nepali).entries.where((e) => e.value.trim().isEmpty), isEmpty);
  });
}
