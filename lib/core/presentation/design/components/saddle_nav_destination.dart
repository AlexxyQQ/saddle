import 'package:flutter/material.dart';

@immutable
class SaddleNavDestination {
  const SaddleNavDestination({
    required this.id,
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final String id;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}
