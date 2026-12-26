import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/crash_countdown_cubit.dart';

class CrashCountdownView extends StatelessWidget {
  const CrashCountdownView({required this.state, super.key});

  final CrashCountdownState state;

  static const double ringSize = 220;
  static const double okHeight = 80;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final seconds = state.secondsLeft;
    return BlocListener<CrashCountdownCubit, CrashCountdownState>(
      listenWhen: (previous, current) =>
          previous.secondsLeft != current.secondsLeft &&
          current.secondsLeft > 0,
      listener: (_, _) {
        unawaited(HapticFeedback.heavyImpact());
        unawaited(SystemSound.play(SystemSoundType.alert));
      },
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Padding(
              padding: const EdgeInsets.all(SaddleSpacing.xxl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: SaddleSpacing.xl,
                children: [
                  if (state.status.isTest)
                    Text(
                      LocaleKeys.features_crashAlert_testBadge.tr(),
                      key: const Key('crash_alert_test_badge'),
                      textAlign: TextAlign.center,
                      style: t.callout.copyWith(color: c.warning),
                    ),
                  Center(
                    child: Semantics(
                      identifier: 'crash_alert_seconds',
                      liveRegion: true,
                      label: LocaleKeys.features_crashAlert_secondsLeft.tr(
                        namedArgs: {'seconds': '$seconds'},
                      ),
                      child: ExcludeSemantics(
                        child: SaddleProgressRing(
                          value: state.fractionLeft,
                          size: ringSize,
                          strokeWidth: 14,
                          tone: SaddleTone.danger,
                          child: Text(
                            '$seconds',
                            key: const Key('crash_alert_seconds'),
                            style: t.displayXL.copyWith(color: c.ink),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    LocaleKeys.features_crashAlert_alertTitle.tr(),
                    textAlign: TextAlign.center,
                    style: t.title1.copyWith(color: c.ink),
                  ),
                  Text(
                    LocaleKeys.features_crashAlert_alertBody.tr(
                      namedArgs: {'seconds': '$seconds'},
                    ),
                    textAlign: TextAlign.center,
                    style: t.body.copyWith(color: c.inkSecondary),
                  ),
                  Semantics(
                    identifier: 'crash_alert_ok',
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: okHeight),
                      child: SaddleButton(
                        key: const Key('crash_alert_ok'),
                        expand: true,
                        label: LocaleKeys.features_crashAlert_ok.tr(),
                        onPressed: () =>
                            unawaited(context.read<CrashCountdownCubit>().ok()),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
