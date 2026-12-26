import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class StatusNote extends StatelessWidget {
  const StatusNote({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: SaddleSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: SaddleSpacing.sm,
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: c.inkTertiary,
            ),
          ),
          Expanded(
            child: Text(text, style: t.caption.copyWith(color: c.inkSecondary)),
          ),
        ],
      ),
    );
  }
}
