import 'dart:async';

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'saddle_sheet_route.dart';

Future<T?> showSaddleSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
  bool showDragHandle = true,
  bool expandable = false,
  bool useRootNavigator = true,
  String? barrierLabel,
  RouteSettings? routeSettings,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  return navigator.push(
    SaddleSheetRoute<T>(
      builder: builder,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      showDragHandle: showDragHandle,
      expandable: expandable,
      barrierLabel:
          barrierLabel ??
          MaterialLocalizations.of(context).modalBarrierDismissLabel,
      settings: routeSettings,
    ),
  );
}

class SaddleSheet extends StatelessWidget {
  const SaddleSheet({
    required this.child,
    super.key,
    this.showDragHandle = true,
    this.bottomPadding = 0,
  });

  final Widget child;
  final bool showDragHandle;

  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final m = SaddleMaterials.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: c.surfaceRaised,
        shape: SaddleRadii.shapeOf(
          SaddleRadii.sheetTop,
          side: BorderSide(color: c.stroke, width: 0.5),
        ),
        shadows: m.shadowHigh,
      ),
      child: ClipRRect(
        borderRadius: SaddleRadii.sheetTop,
        child: Material(
          type: MaterialType.transparency,
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (showDragHandle)
                  ExcludeSemantics(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: SaddleSpacing.sm + 2,
                        ),
                        child: DecoratedBox(
                          key: const Key('saddle_sheet_handle'),
                          decoration: BoxDecoration(
                            color: c.strokeStrong,
                            borderRadius: SaddleRadii.pillAll,
                          ),
                          child: const SizedBox(width: 36, height: 5),
                        ),
                      ),
                    ),
                  ),
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
