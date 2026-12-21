import 'package:flutter/material.dart';

import '../../../../config/constants/gen/assets.gen.dart';

enum RideBasemap {
  positron(background: Color(0xFFF2F3F0)),
  darkMatter(background: Color(0xFF0C0C0C));

  const RideBasemap({required this.background});

  factory RideBasemap.of({required Brightness brightness}) =>
      brightness == Brightness.dark ? darkMatter : positron;

  final Color background;

  bool get dark => this == darkMatter;

  String get style => switch (this) {
    positron => Assets.map.positron.style,
    darkMatter => Assets.map.darkMatter.style,
  };

  String get spriteIndex => switch (this) {
    positron => Assets.map.positron.sprite2xJson,
    darkMatter => Assets.map.darkMatter.sprite2xJson,
  };

  String get spriteAtlas => switch (this) {
    positron => Assets.map.positron.sprite2xPng.path,
    darkMatter => Assets.map.darkMatter.sprite2xPng.path,
  };
}
