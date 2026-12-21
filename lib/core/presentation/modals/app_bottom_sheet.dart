import 'package:flutter/material.dart';

import '../design/tokens/tokens.dart';

class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    required this.child,
    this.title,
    this.actions = const [],
    super.key,
  });

  final String? title;

  final Widget child;

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SaddleSpacing.xxl,
              SaddleSpacing.xs,
              SaddleSpacing.xxl,
              SaddleSpacing.md,
            ),
            child: Text(title!, style: t.title2.copyWith(color: c.ink)),
          ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: SaddleSpacing.xxl),
            child: child,
          ),
        ),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SaddleSpacing.xxl,
              SaddleSpacing.lg,
              SaddleSpacing.xxl,
              SaddleSpacing.lg,
            ),
            child: OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: SaddleSpacing.sm,
              overflowSpacing: SaddleSpacing.sm,
              children: actions,
            ),
          ),
      ],
    );
  }
}
