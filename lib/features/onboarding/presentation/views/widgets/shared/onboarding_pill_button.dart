import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';

class OnboardingPillButton extends StatelessWidget {
  const OnboardingPillButton({
    required this.identifier,
    required this.label,
    required this.icon,
    required this.onPressed,
    super.key,
  });

  final String identifier;

  final String label;

  final IconData icon;

  final VoidCallback? onPressed;

  static const double minHeight = 56;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: identifier,
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: SaddleButton(
        key: Key(identifier),
        label: label,
        icon: icon,
        expand: true,
        onPressed: onPressed,
      ),
    );
  }
}
