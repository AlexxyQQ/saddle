import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../motion/haptics.dart';
import '../motion/saddle_motion.dart';
import '../motion/saddle_springs.dart';
import '../motion/spring_controller.dart';
import '../tokens/tokens.dart';
import 'saddle_toast_request.dart';

class SaddleToastView extends StatefulWidget {
  const SaddleToastView({
    required this.request,
    required this.onDismissed,
    super.key,
  });

  final SaddleToastRequest request;
  final VoidCallback onDismissed;

  @override
  State<SaddleToastView> createState() => _SaddleToastViewState();
}

class _SaddleToastViewState extends State<SaddleToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
  );
  Timer? _timer;
  bool _closing = false;
  bool _started = false;
  bool _reduced = false;
  double _raw = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = SaddleMotion.reduced(context);
    if (!_started) {
      _started = true;
      unawaited(Haptics.play(_haptic(widget.request.tone)));
      unawaited(_animate(1, SaddleSpring.sheet));
      _armTimer(widget.request.duration);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pos.dispose();
    super.dispose();
  }

  static SaddleHaptic _haptic(SaddleTone tone) => switch (tone) {
    SaddleTone.success => SaddleHaptic.success,
    SaddleTone.warning => SaddleHaptic.warning,
    SaddleTone.danger => SaddleHaptic.error,
    SaddleTone.accent => SaddleHaptic.selection,
    SaddleTone.neutral => SaddleHaptic.light,
  };

  TickerFuture _animate(
    double target,
    SaddleSpring spring, {
    double velocity = 0,
  }) {
    if (_reduced) {
      return _pos.animateTo(
        target,
        duration: SaddleMotion.quick,
        curve: Curves.easeOut,
      );
    }
    return _pos.springTo(target, spring: spring, velocity: velocity);
  }

  void _armTimer(Duration d) {
    _timer?.cancel();
    _timer = Timer(d, _dismiss);
  }

  void _dismiss({double velocity = 0}) {
    if (_closing) {
      return;
    }
    _closing = true;
    _timer?.cancel();
    unawaited(
      _animate(0, SaddleSpring.snappy, velocity: velocity).then((_) {
        if (mounted) {
          widget.onDismissed();
        }
      }),
    );
  }

  double get _height => math.max(1, context.size?.height ?? 1);

  void _dragStart(DragStartDetails details) {
    if (_closing) {
      return;
    }
    _timer?.cancel();
    _pos.stop();
    _raw = (_pos.value - 1) * _height;
  }

  void _dragUpdate(DragUpdateDetails details) {
    if (_closing) {
      return;
    }
    _raw += details.delta.dy;
    final h = _height;
    if (_raw <= 0) {
      _pos.value = 1 + _raw / h;
    } else {
      _pos.value = 1 + (_raw * h * 0.55) / (h + 0.55 * _raw) / h;
    }
  }

  void _dragEnd(DragEndDetails details) {
    if (_closing) {
      return;
    }
    final vy = details.velocity.pixelsPerSecond.dy;
    final h = _height;
    final projected = _raw + (vy / 1000) * 0.998 / (1 - 0.998);
    if (projected < -h * 0.5) {
      _dismiss(velocity: vy / h);
    } else {
      unawaited(_animate(1, SaddleSpring.sheet, velocity: vy / h));
      _armTimer(const Duration(milliseconds: 1500));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final m = SaddleMaterials.of(context);
    final t = SaddleType.of(context);
    final r = widget.request;
    final fg = r.tone.foreground(c);
    final topInset = MediaQuery.paddingOf(context).top;
    final icon = r.icon ?? _defaultIcon(r.tone);

    final card = ClipRRect(
      borderRadius: SaddleRadii.lgAll,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: m.blurRegular, sigmaY: m.blurRegular),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.glassFill,
            borderRadius: SaddleRadii.lgAll,
            border: Border.all(color: c.glassBorder, width: 0.5),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SaddleSpacing.md,
              vertical: SaddleSpacing.md,
            ),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: r.tone.soft(c),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: 32,
                    child: Icon(icon, size: 18, color: fg),
                  ),
                ),
                const SizedBox(width: SaddleSpacing.md),
                Expanded(
                  child: Text(
                    r.message,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: t.callout.copyWith(color: c.ink),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            SaddleSpacing.screenGutter,
            SaddleSpacing.sm,
            SaddleSpacing.screenGutter,
            0,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: GestureDetector(
                onVerticalDragStart: _dragStart,
                onVerticalDragUpdate: _dragUpdate,
                onVerticalDragEnd: _dragEnd,
                child: AnimatedBuilder(
                  animation: _pos,
                  child: Semantics(
                    container: true,
                    liveRegion: true,
                    onDismiss: _dismiss,
                    child: Material(
                      type: MaterialType.transparency,
                      child: card,
                    ),
                  ),
                  builder: (context, child) {
                    final p = _pos.value;
                    if (_reduced) {
                      return Opacity(opacity: p.clamp(0.0, 1.0), child: child);
                    }
                    final hidden = 1 - p;
                    return Opacity(
                      opacity: (1 - hidden * 0.6).clamp(0.0, 1.0),
                      child: FractionalTranslation(
                        translation: Offset(0, -hidden),
                        child: Transform.translate(
                          offset: Offset(
                            0,
                            -hidden * (topInset + SaddleSpacing.sm),
                          ),
                          child: child,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static IconData _defaultIcon(SaddleTone tone) => switch (tone) {
    SaddleTone.success => Icons.check_rounded,
    SaddleTone.warning => Icons.warning_amber_rounded,
    SaddleTone.danger => Icons.error_outline_rounded,
    SaddleTone.accent => Icons.bolt_rounded,
    SaddleTone.neutral => Icons.info_outline_rounded,
  };
}
