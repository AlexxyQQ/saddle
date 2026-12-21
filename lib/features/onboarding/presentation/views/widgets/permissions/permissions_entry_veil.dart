import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';
import 'clearing_wisps_painter.dart';

class PermissionsEntryVeil extends StatefulWidget {
  const PermissionsEntryVeil({super.key});

  static const Duration duration = Duration(milliseconds: 1200);

  static const double whiteoutShare = 0.42;

  @override
  State<PermissionsEntryVeil> createState() => _PermissionsEntryVeilState();
}

class _PermissionsEntryVeilState extends State<PermissionsEntryVeil>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: PermissionsEntryVeil.duration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      unawaited(_controller.forward());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            if (_controller.isCompleted) {
              return const SizedBox.shrink();
            }
            return Stack(
              key: const Key('onboarding_permissions_entry_veil'),
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: ClearingWispsPainter(
                    progress: _controller,
                    color: c.inkSecondary,
                  ),
                ),
                Opacity(
                  opacity:
                      1 -
                      Curves.easeOut.transform(
                        (_controller.value / PermissionsEntryVeil.whiteoutShare)
                            .clamp(0.0, 1.0),
                      ),
                  child: ColoredBox(color: c.ink),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
