import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';

class OnboardingBackButton extends StatelessWidget {
  const OnboardingBackButton({
    required this.identifier,
    required this.onPressed,
    this.semanticLabel,
    super.key,
  });

  final String identifier;

  final VoidCallback onPressed;

  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final label =
        semanticLabel ?? MaterialLocalizations.of(context).backButtonTooltip;
    return Semantics(
      identifier: identifier,
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onPressed,
      child: SaddleIconButton(
        key: Key(identifier),
        icon: Icons.chevron_left,
        variant: SaddleIconButtonVariant.glass,
        semanticLabel: label,
        onPressed: onPressed,
      ),
    );
  }
}
