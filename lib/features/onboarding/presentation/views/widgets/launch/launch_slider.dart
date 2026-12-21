import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../../core/presentation/design/design.dart';

class LaunchSlider extends StatefulWidget {
  const LaunchSlider({
    required this.progress,
    required this.launched,
    required this.onLaunch,
    required this.thumbListener,
    super.key,
  });
  final double progress;
  final bool launched;
  final VoidCallback onLaunch;
  final Widget Function(Widget) thumbListener;
  @override
  State<LaunchSlider> createState() => _LaunchSliderState();
}

class _LaunchSliderState extends State<LaunchSlider>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _focus = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      unawaited(_pulse.repeat());
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final radius = BorderRadius.circular(28);
    const id = 'onboarding_launch_slider';
    return Semantics(
      key: const Key(id),
      identifier: id,
      button: true,
      enabled: !widget.launched,
      label: LocaleKeys.features_onboarding_launch_slider_semanticLabel.tr(),
      hint: LocaleKeys.features_onboarding_launch_slider_semanticHint.tr(),
      value: LocaleKeys.features_onboarding_launch_slider_semanticValue.tr(
        namedArgs: {
          'percent':
              '${widget.launched ? 100 : (widget.progress * 100).round()}',
        },
      ),
      onTap: widget.launched ? null : widget.onLaunch,
      child: ExcludeSemantics(
        child: FocusableActionDetector(
          onShowFocusHighlight: (value) => setState(() => _focus = value),
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.arrowRight): ActivateIntent(),
          },
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onLaunch();
                return null;
              },
            ),
          },
          child: SizedBox(
            height: 56,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.glassFill,
                borderRadius: radius,
                border: Border.all(color: _focus ? c.accent : c.glassBorder),
              ),
              child: LayoutBuilder(
                builder: (context, box) {
                  final travel =
                      (box.maxWidth - 56).clamp(0.0, double.infinity) *
                      widget.progress;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        left: 6,
                        top: 6,
                        height: 44,
                        width: 44 + travel,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.accent.withValues(alpha: .25),
                            borderRadius: radius,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 50,
                        right: 46,
                        child: Opacity(
                          opacity: widget.launched
                              ? 1
                              : (1 - widget.progress * .9).clamp(.2, 1),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              (widget.launched
                                      ? LocaleKeys
                                            .features_onboarding_launch_slider_starting
                                      : LocaleKeys
                                            .features_onboarding_launch_slider_label)
                                  .tr(),
                              style: t.bodyStrong.copyWith(color: c.ink),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 18,
                        child: AnimatedBuilder(
                          animation: _pulse,
                          builder: (context, child) => SizedBox(
                            width: 26,
                            height: 16,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                for (var i = 0; i < 3; i++) _chevron(i, c),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 6 + travel,
                        top: 6,
                        width: 44,
                        height: 44,
                        child: widget.thumbListener(
                          DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: c.ink,
                            ),
                            child: Icon(
                              widget.launched ? Icons.two_wheeler : Icons.check,
                              size: 16,
                              color: c.surface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chevron(int i, SaddleColors c) {
    final phase = (_pulse.value - i * 180 / 1400) % 1;
    final wave = _pulse.isAnimating
        ? Curves.easeInOut.transform(1 - (2 * phase - 1).abs())
        : 0.0;
    return Positioned(
      left: i * 6 + wave * 4,
      child: Icon(
        Icons.chevron_right,
        size: 14,
        color: c.ink.withValues(
          alpha: _pulse.isAnimating ? 0.4 + .6 * wave : 1,
        ),
      ),
    );
  }
}
