import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';
import '../../../../domain/enums/pairing_status.dart';
import '../../../bloc/pairing/onboarding_pairing_bloc.dart';
import '../../../enums/pairing_status_content.dart';
import 'sonar_radar_painter.dart';

class PairingRadar extends StatefulWidget {
  const PairingRadar({required this.state, required this.onConnect, super.key});
  final OnboardingPairingState state;
  final VoidCallback onConnect;

  @override
  State<PairingRadar> createState() => _PairingRadarState();
}

class _PairingRadarState extends State<PairingRadar>
    with SingleTickerProviderStateMixin {
  late final _phase = AnimationController(vsync: this);
  bool _reducedMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(PairingRadar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.status != widget.state.status) {
      _syncAnimation();
      if (widget.state.status == PairingStatus.connected) {
        unawaited(Haptics.play(SaddleHaptic.success));
      }
    }
  }

  void _syncAnimation() {
    final status = widget.state.status;
    if (_reducedMotion || !status.isSweeping) {
      _phase.stop();
    } else {
      unawaited(_phase.repeat(period: status.sweepPeriod));
    }
  }

  @override
  void dispose() {
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    Localizations.localeOf(context);
    final state = widget.state;
    final connected = state.status == PairingStatus.connected;
    final ready = state.status == PairingStatus.ready;
    final accent = connected ? c.success : c.accent;
    const identifier = 'onboarding_pairing_blip';
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: SonarRadarPainter(
                phase: _phase,
                accent: accent,
                gridColor: c.ink,
                sweeping: state.status.isSweeping,
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.canvas,
            shape: BoxShape.circle,
            border: Border.all(color: accent),
            boxShadow: [
              BoxShadow(color: accent.withValues(alpha: .4), blurRadius: 24),
            ],
          ),
          child: SizedBox.square(
            dimension: 48,
            child: SpringBuilder(
              value: connected ? 1 : 0,
              spring: SaddleSpring.bouncy,
              builder: (context, v, child) => Transform.scale(
                scale: connected ? 0.6 + 0.4 * v : 1,
                child: child,
              ),
              child: Icon(
                state.status.radarIcon,
                color: accent,
                semanticLabel: state.radarSemanticLabel,
              ),
            ),
          ),
        ),
        if (state.showsBlip)
          Align(
            alignment: const Alignment(.68, -.68),
            child: Semantics(
              identifier: identifier,
              button: ready,
              excludeSemantics: true,
              label: state.blipSemanticLabel,
              onTap: ready ? widget.onConnect : null,
              child: GestureDetector(
                key: const Key(identifier),
                behavior: HitTestBehavior.opaque,
                onTap: ready ? widget.onConnect : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: .45),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        state.blipLabel,
                        style: t.numeric
                            .copyWith(fontSize: 11, fontWeight: FontWeight.w700)
                            .copyWith(color: c.surface),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
