import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/service_entry.dart';
import '../../bloc/care_bloc.dart';
import '../../enums/service_status_content.dart';
import '../../formatters/service_guide_format.dart';
import 'care_guide_mark_done.dart';

class CareGuideHero extends StatelessWidget {
  const CareGuideHero({
    required this.state,
    required this.entry,
    required this.onSchedule,
    super.key,
  });

  final CareState state;
  final ServiceEntry entry;
  final VoidCallback onSchedule;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final tone = entry.status.tone;
    final title = ServiceGuideFormat.title(entry: entry);
    final value = ServiceGuideFormat.mainValue(entry: entry);
    final caption = ServiceGuideFormat.caption(entry: entry);
    final due = ServiceGuideFormat.dueText(entry: entry, locale: state.locale);
    final plan = state.servicePlan;
    final summary = ServiceGuideFormat.subtitle(
      entry: entry,
      locale: state.locale,
    );
    return KeyedSubtree(
      key: const Key('care_guide_hero'),
      child: Semantics(
        identifier: 'care_guide_hero',
        container: true,
        label: LocaleKeys.features_care_guide_heroLabel.tr(
          args: [title, summary],
        ),
        child: SaddleCard(
          tone: tone,
          padding: const EdgeInsets.all(SaddleSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: SaddleSpacing.md,
            children: [
              Row(
                spacing: SaddleSpacing.md,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: SaddleSpacing.xs,
                      children: [
                        Text(
                          LocaleKeys.features_care_guide_nextOverline
                              .tr()
                              .toUpperCase(),
                          style: t.overline.copyWith(color: tone.foreground(c)),
                        ),
                        Text(title, style: t.title2.copyWith(color: c.ink)),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: SaddleStatusBadge(
                            label: entry.status.label,
                            tone: tone,
                            icon: entry.status.icon,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SaddleProgressRing(
                    value: entry.progress,
                    size: 72,
                    strokeWidth: 7,
                    tone: tone,
                    semanticLabel: LocaleKeys.features_care_guide_progressLabel
                        .tr(),
                    child: Icon(
                      entry.status.icon,
                      size: 24,
                      color: tone.foreground(c),
                    ),
                  ),
                ],
              ),
              if (value != null && caption != null)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: SaddleSpacing.sm,
                  children: [
                    AnimatedNumber(
                      key: const Key('care_guide_hero_number'),
                      value: value.abs().toDouble(),
                      format: (number) => ServiceGuideFormat.number(
                        value: number.round(),
                        locale: state.locale,
                      ),
                      style: t.displayXL.copyWith(color: c.ink),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: SaddleSpacing.sm),
                      child: Text(
                        caption,
                        style: t.callout.copyWith(color: c.inkSecondary),
                      ),
                    ),
                  ],
                ),
              if (due != null)
                Text(due, style: t.callout.copyWith(color: c.inkSecondary)),
              Text(
                LocaleKeys.features_care_guide_every.tr(
                  args: ['${plan.intervalKm}', '${plan.intervalMonths}'],
                ),
                style: t.footnote.copyWith(color: c.inkTertiary),
              ),
              Wrap(
                spacing: SaddleSpacing.sm,
                runSpacing: SaddleSpacing.sm,
                children: [
                  CareGuideMarkDone(
                    state: state,
                    entry: entry,
                    id: 'care_guide_mark_done',
                  ),
                  Semantics(
                    identifier: 'care_guide_schedule',
                    child: SaddleButton(
                      key: const Key('care_guide_schedule'),
                      variant: SaddleButtonVariant.tonal,
                      label: LocaleKeys.features_care_guide_schedule.tr(),
                      icon: Icons.format_list_bulleted_rounded,
                      onPressed: onSchedule,
                    ),
                  ),
                ],
              ),
              if (!state.canMarkDone)
                Text(
                  LocaleKeys.features_care_guide_needsOdometer.tr(),
                  style: t.footnote.copyWith(color: c.inkTertiary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
