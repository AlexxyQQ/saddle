import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';

class OnboardingTextButton extends StatelessWidget {
  const OnboardingTextButton({
    required this.identifier,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String identifier;
  final String label;
  final VoidCallback? onPressed;

  static const double minHeight = 48;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: identifier,
      child: SaddleButton(
        key: Key(identifier),
        label: label,
        variant: SaddleButtonVariant.ghost,
        expand: true,
        onPressed: onPressed,
      ),
    );
  }
}
