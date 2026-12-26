import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/crash_alert_status.dart';
import '../../../domain/enums/crash_phase.dart';
import '../../../domain/enums/emergency_service.dart';
import '../../bloc/crash_countdown_cubit.dart';
import '../../enums/crash_alert_status_content.dart';
import 'crash_call_button.dart';
import 'crash_delivery_tile.dart';

class CrashResultView extends StatelessWidget {
  const CrashResultView({required this.status, super.key});

  final CrashAlertStatus status;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final cubit = context.read<CrashCountdownCubit>();
    final finished = status.phase == CrashPhase.finished;
    final real = !status.isTest && finished;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Padding(
            padding: const EdgeInsets.all(SaddleSpacing.xxl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: SaddleSpacing.md,
              children: [
                Semantics(
                  identifier: 'crash_alert_result_title',
                  header: true,
                  liveRegion: true,
                  child: Text(
                    status.resultTitle,
                    textAlign: TextAlign.center,
                    style: t.title1.copyWith(color: c.ink),
                  ),
                ),
                Text(
                  status.resultBody,
                  textAlign: TextAlign.center,
                  style: t.body.copyWith(color: c.inkSecondary),
                ),
                if (status.phase == CrashPhase.sending)
                  const Center(child: SaddleSkeleton.line(width: 160)),
                for (final delivery in status.deliveries)
                  CrashDeliveryTile(delivery: delivery),
                if (real && !status.messageMode.sendsByItself)
                  Semantics(
                    identifier: 'crash_alert_compose',
                    child: SaddleButton(
                      key: const Key('crash_alert_compose'),
                      expand: true,
                      icon: Icons.sms_outlined,
                      label: LocaleKeys.features_crashAlert_result_compose.tr(),
                      onPressed: () => unawaited(cubit.compose()),
                    ),
                  ),
                if (real) ...[
                  for (final delivery in status.deliveries)
                    CrashCallButton(
                      id: 'crash_alert_call_${delivery.contact.id}',
                      label: LocaleKeys.features_crashAlert_result_call.tr(
                        namedArgs: {'name': delivery.contact.name},
                      ),
                      number: delivery.contact.number,
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: SaddleSpacing.sm),
                    child: Text(
                      LocaleKeys.features_crashAlert_result_emergency.tr(),
                      style: t.callout.copyWith(color: c.inkSecondary),
                    ),
                  ),
                  for (final service in EmergencyService.values)
                    CrashCallButton(
                      id: 'crash_alert_call_${service.name}',
                      variant: SaddleButtonVariant.secondary,
                      label: switch (service) {
                        EmergencyService.police =>
                          LocaleKeys.features_crashAlert_result_police.tr(
                            namedArgs: {'number': service.number},
                          ),
                        EmergencyService.ambulance =>
                          LocaleKeys.features_crashAlert_result_ambulance.tr(
                            namedArgs: {'number': service.number},
                          ),
                        EmergencyService.trafficPolice =>
                          LocaleKeys.features_crashAlert_result_traffic.tr(
                            namedArgs: {'number': service.number},
                          ),
                      },
                      number: service.number,
                    ),
                ],
                if (finished)
                  Padding(
                    padding: const EdgeInsets.only(top: SaddleSpacing.md),
                    child: Semantics(
                      identifier: 'crash_alert_done',
                      child: SaddleButton(
                        key: const Key('crash_alert_done'),
                        variant: SaddleButtonVariant.ghost,
                        expand: true,
                        label: LocaleKeys.features_crashAlert_result_done.tr(),
                        onPressed: () => unawaited(cubit.dismiss()),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
