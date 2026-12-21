import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/service_entry.dart';
import '../../bloc/care_bloc.dart';
import '../../enums/service_status_content.dart';
import '../../enums/service_work_content.dart';
import '../../formatters/service_guide_format.dart';
import 'care_guide_mark_done.dart';

class CareGuideEntryTile extends StatefulWidget {
  const CareGuideEntryTile({
    required this.state,
    required this.entry,
    required this.index,
    super.key,
  });

  final CareState state;
  final ServiceEntry entry;
  final int index;

  @override
  State<CareGuideEntryTile> createState() => _CareGuideEntryTileState();
}

class _CareGuideEntryTileState extends State<CareGuideEntryTile> {
  late bool _open = widget.entry.isNext;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final entry = widget.entry;
    final state = widget.state;
    final id = 'care_guide_entry_${widget.index}';
    final title = ServiceGuideFormat.title(entry: entry);
    final tone = entry.status.tone;
    final reduced = SaddleMotion.reduced(context);
    final due = entry.status.isDone
        ? null
        : ServiceGuideFormat.dueText(entry: entry, locale: state.locale);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: entry.isNext ? tone.soft(c) : null,
        borderRadius: SaddleRadii.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            identifier: id,
            expanded: _open,
            child: SaddleListTile(
              key: Key(id),
              tone: tone,
              leading: Icon(entry.status.icon, color: tone.foreground(c)),
              title: title,
              subtitle: ServiceGuideFormat.subtitle(
                entry: entry,
                locale: state.locale,
              ),
              onTap: () => setState(() => _open = !_open),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: SaddleSpacing.xs,
                children: [
                  if (entry.isNext)
                    SaddleStatusBadge(
                      label: LocaleKeys.features_care_guide_nextBadge.tr(),
                      tone: tone,
                    ),
                  Icon(
                    _open
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    semanticLabel:
                        (_open
                                ? LocaleKeys.features_care_guide_hideWork
                                : LocaleKeys.features_care_guide_showWork)
                            .tr(args: [title]),
                    color: c.inkTertiary,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: reduced ? Duration.zero : SaddleMotion.quick,
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _open
                ? Padding(
                    key: Key('${id}_work'),
                    padding: const EdgeInsets.fromLTRB(
                      SaddleSpacing.lg,
                      0,
                      SaddleSpacing.lg,
                      SaddleSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: SaddleSpacing.sm,
                      children: [
                        if (due != null)
                          Text(
                            due,
                            style: t.callout.copyWith(color: c.inkSecondary),
                          ),
                        Semantics(
                          header: true,
                          child: Text(
                            LocaleKeys.features_care_guide_workTitle
                                .tr()
                                .toUpperCase(),
                            style: t.overline.copyWith(color: c.inkTertiary),
                          ),
                        ),
                        for (final work in entry.work)
                          Row(
                            key: Key('${id}_${work.name}'),
                            spacing: SaddleSpacing.sm,
                            children: [
                              Icon(work.icon, size: 18, color: c.inkSecondary),
                              Expanded(
                                child: Text(
                                  work.title,
                                  style: t.body.copyWith(color: c.ink),
                                ),
                              ),
                            ],
                          ),
                        if (entry.isNext)
                          Padding(
                            padding: const EdgeInsets.only(
                              top: SaddleSpacing.xs,
                            ),
                            child: CareGuideMarkDone(
                              state: state,
                              entry: entry,
                              id: 'care_guide_sheet_mark_done',
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
