import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

class SaddleToastRequest {
  const SaddleToastRequest({
    required this.overlay,
    required this.message,
    required this.tone,
    required this.icon,
    required this.duration,
  });

  final OverlayState overlay;
  final String message;
  final SaddleTone tone;
  final IconData? icon;
  final Duration duration;
}
