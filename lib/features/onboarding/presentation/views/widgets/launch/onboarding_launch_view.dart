import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../../core/presentation/design/design.dart';
import '../shared/onboarding_backdrop.dart';
import '../shared/onboarding_step_indicator.dart';
import 'launch_intro.dart';
import 'launch_slider.dart';
import 'launch_smoke.dart';
import 'launch_vehicle.dart';

class OnboardingLaunchView extends StatefulWidget {
  const OnboardingLaunchView({required this.onLaunched, super.key});

  final FutureOr<void> Function() onLaunched;
  @override
  State<OnboardingLaunchView> createState() => _OnboardingLaunchViewState();
}

class _OnboardingLaunchViewState extends State<OnboardingLaunchView>
    with TickerProviderStateMixin {
  static const _settle = Cubic(.22, 1, .36, 1);
  static const _accelerate = Cubic(.32, 0, .67, 0);
  late final _drag = AnimationController(vsync: this);
  late final _launch = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 840),
  );
  late final _motion = Listenable.merge([_drag, _launch]);
  bool _launched = false;
  int? _pointer;
  double _origin = 0;
  double _start = 0;
  void _go() {
    if (_launched) {
      return;
    }
    _drag.stop();
    setState(() {
      _launched = true;
      _pointer = null;
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _launch.value = 1;
      unawaited(_handOff());
    } else {
      unawaited(_launch.forward().then((_) => _handOff()));
    }
  }

  Future<void> _handOff() async {
    final departure = widget.onLaunched();
    if (departure is! Future<void>) {
      return;
    }
    try {
      await departure;
    } finally {
      if (mounted) {
        _drag.value = 0;
        _launch.value = 0;
        setState(() => _launched = false);
      }
    }
  }

  Widget _handle(Widget child, double travel) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        if (_launched || _pointer != null) {
          return;
        }
        _drag.stop();
        _pointer = event.pointer;
        _origin = event.position.dx;
        _start = _drag.value;
      },
      onPointerMove: (event) {
        if (event.pointer != _pointer) {
          return;
        }
        _drag.value = (_start + (event.position.dx - _origin) / travel).clamp(
          0,
          1,
        );
        if (_drag.value >= .92) {
          _go();
        }
      },
      onPointerUp: (event) => _release(event.pointer),
      onPointerCancel: (event) => _release(event.pointer),
      child: child,
    );
  }

  void _release(int pointer) {
    if (pointer != _pointer) {
      return;
    }
    _pointer = null;
    if (_drag.value >= .8) {
      _go();
    } else if (MediaQuery.disableAnimationsOf(context)) {
      _drag.value = 0;
    } else {
      unawaited(
        _drag.animateBack(
          0,
          duration: const Duration(milliseconds: 260),
          curve: _settle,
        ),
      );
    }
  }

  @override
  void dispose() {
    _drag.dispose();
    _launch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final safe = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final travel = math.max(1.0, w - safe.horizontal - 48 - 56);
        final artH = h * .68, artW = artH * 1200 / 896;
        return AnimatedBuilder(
          animation: _motion,
          builder: (context, child) {
            final ms = _launch.value * 840;
            final ride = _accelerate.transform((ms / 700).clamp(0, 1));
            final drag = _drag.value;
            final shift = drag * 240 + (w * 1.55 - drag * 240) * ride;
            final x = -artW * .76 + shift, y = (h - artH) / 2 - 16;
            final thumb =
                drag + (1 - drag) * _settle.transform((ms / 220).clamp(0, 1));
            final veil = const Cubic(
              .4,
              0,
              .2,
              1,
            ).transform(((ms - 460) / 300).clamp(0, 1));
            return Stack(
              fit: StackFit.expand,
              children: [
                const OnboardingBackdrop(horizonFraction: .26),
                _handle(
                  Semantics(
                    image: true,
                    label: LocaleKeys.features_onboarding_launch_vehicleArtLabel
                        .tr(),
                    child: Stack(
                      children: [
                        Positioned(
                          left: x,
                          top: y,
                          width: artW,
                          height: artH,
                          child: LaunchVehicle(
                            turns: drag * 3 + (8 - drag * 3) * ride,
                          ),
                        ),
                      ],
                    ),
                  ),
                  travel,
                ),
                if (!MediaQuery.disableAnimationsOf(context) &&
                    !_launch.isCompleted)
                  IgnorePointer(
                    child: LaunchSmoke(
                      progress: drag,
                      launched: _launched,
                      color: c.inkSecondary,
                      tint: c.canvas,
                      origin: Offset(
                        _launched
                            ? (x + artW * (.1092 + .2267 * .35)).clamp(
                                30.0,
                                math.max(30.0, w - 20),
                              )
                            : math.max(12.0, x + artW * (.1092 + .2267 * .3)),
                        y +
                            artH * .6217 +
                            artW * .2267 * (_launched ? 0.72 : .75),
                      ),
                    ),
                  ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 112,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            c.canvas.withValues(alpha: .8),
                            c.canvas.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 320,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            c.canvas,
                            c.canvas.withValues(alpha: .85),
                            c.canvas.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Align(
                          alignment: Alignment.centerRight,
                          child: OnboardingStepIndicator(currentStep: 1),
                        ),
                        const SizedBox(height: 12),
                        const Expanded(
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: SingleChildScrollView(child: LaunchIntro()),
                          ),
                        ),
                        const SizedBox(height: 24),
                        LaunchSlider(
                          progress: thumb,
                          launched: _launched,
                          onLaunch: _go,
                          thumbListener: (child) => _handle(child, travel),
                        ),
                      ],
                    ),
                  ),
                ),
                if (veil > 0)
                  IgnorePointer(
                    child: ColoredBox(color: c.ink.withValues(alpha: veil)),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
