import 'package:flutter/material.dart';

import 'saddle_sheet_page.dart';

class SaddleSheetRoute<T> extends PopupRoute<T> {
  SaddleSheetRoute({
    required this.builder,
    required this.capturedThemes,
    required this.isDismissible,
    required this.enableDrag,
    required this.showDragHandle,
    required this.expandable,
    required this.barrierLabel,
    super.settings,
  });

  final WidgetBuilder builder;
  final CapturedThemes capturedThemes;
  final bool isDismissible;
  final bool enableDrag;
  final bool showDragHandle;
  final bool expandable;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => false;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 380);

  void popInstant() {
    controller?.reverseDuration = Duration.zero;
    if (isCurrent) {
      navigator?.pop();
    } else {
      navigator?.removeRoute(this);
    }
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => capturedThemes.wrap(
    Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: SaddleSheetPage<T>(route: this),
    ),
  );
}
