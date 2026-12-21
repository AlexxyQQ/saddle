import 'package:flutter/material.dart';

@immutable
class SaddleSegment<T> {
  const SaddleSegment({required this.value, required this.label});

  final T value;
  final String label;
}
