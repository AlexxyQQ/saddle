import 'dart:ui';

import 'package:flutter/material.dart';

import '../motion/saddle_motion.dart';
import '../tokens/tokens.dart';
import 'saddle_dialog_transition.dart';

Future<T?> showSaddleDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = true,
  String? barrierLabel,
  RouteSettings? routeSettings,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final c = SaddleColors.of(context);
  final m = SaddleMaterials.of(context);
  return navigator.push(
    RawDialogRoute<T>(
      settings: routeSettings,
      barrierDismissible: barrierDismissible,
      barrierLabel:
          barrierLabel ??
          MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: c.scrim.withValues(alpha: m.scrimOpacity),
      transitionDuration: const Duration(milliseconds: 450),
      pageBuilder: (context, _, _) => themes.wrap(
        SafeArea(
          child: AnimatedPadding(
            padding:
                MediaQuery.viewInsetsOf(context) +
                const EdgeInsets.all(SaddleSpacing.xxl),
            duration: SaddleMotion.instant,
            child: Center(child: Builder(builder: builder)),
          ),
        ),
      ),
      transitionBuilder: (context, animation, _, child) =>
          SaddleDialogTransition(animation: animation, child: child),
    ),
  );
}

class SaddleDialog extends StatelessWidget {
  const SaddleDialog({
    super.key,
    this.title,
    this.message,
    this.content,
    this.actions = const [],
    this.glass = false,
  });

  final String? title;
  final String? message;

  final Widget? content;
  final List<Widget> actions;

  final bool glass;

  static Widget button({
    required String label,
    required VoidCallback? onPressed,
    Key? key,
    bool primary = false,
    bool destructive = false,
  }) {
    const minSize = Size(0, SaddleSpacing.minTouchTarget);
    return Builder(
      builder: (context) {
        final c = SaddleColors.of(context);
        if (primary || destructive) {
          return FilledButton(
            key: key,
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              minimumSize: minSize,
              backgroundColor: destructive ? c.danger : null,
              foregroundColor: destructive ? c.onDanger : null,
            ),
            child: Text(label),
          );
        }
        return TextButton(
          key: key,
          onPressed: onPressed,
          style: TextButton.styleFrom(minimumSize: minSize),
          child: Text(label),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final m = SaddleMaterials.of(context);
    final t = SaddleType.of(context);
    final shape = SaddleRadii.shape(
      SaddleRadii.xl,
      side: BorderSide(color: glass ? c.glassBorder : c.stroke, width: 0.5),
    );

    Widget body = Padding(
      padding: const EdgeInsets.fromLTRB(
        SaddleSpacing.xxl,
        SaddleSpacing.xxl,
        SaddleSpacing.xxl,
        SaddleSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(title!, style: t.title2.copyWith(color: c.ink)),
                  if (title != null && (message != null || content != null))
                    const SizedBox(height: SaddleSpacing.sm),
                  if (message != null)
                    Text(
                      message!,
                      style: t.body.copyWith(color: c.inkSecondary),
                    ),
                  if (message != null && content != null)
                    const SizedBox(height: SaddleSpacing.md),
                  ?content,
                ],
              ),
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: SaddleSpacing.lg),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: SaddleSpacing.sm,
              overflowSpacing: SaddleSpacing.sm,
              children: actions,
            ),
          ],
        ],
      ),
    );

    body = Material(type: MaterialType.transparency, child: body);

    final Widget card = glass
        ? ClipPath(
            clipper: ShapeBorderClipper(shape: shape),
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: m.blurRegular,
                sigmaY: m.blurRegular,
              ),
              child: DecoratedBox(
                decoration: ShapeDecoration(color: c.glassFill, shape: shape),
                child: body,
              ),
            ),
          )
        : DecoratedBox(
            decoration: ShapeDecoration(
              color: c.surfaceRaised,
              shape: shape,
              shadows: m.shadowHigh,
            ),
            child: body,
          );

    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      namesRoute: title != null,
      label: title,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 400),
        child: card,
      ),
    );
  }
}
