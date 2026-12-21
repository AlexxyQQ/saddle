import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/care_status.dart';
import '../../bloc/care_bloc.dart';
import '../../enums/care_item_content.dart';
import '../../enums/care_urgency_content.dart';
import '../../formatters/care_format.dart';
import 'care_item_dialog.dart';

class CareItemTile extends StatelessWidget {
  const CareItemTile({required this.status, required this.state, super.key});

  final CareStatus status;
  final CareState state;

  Future<void> _pickDate(BuildContext context) async {
    final bloc = context.read<CareBloc>();
    final now = state.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: status.record.due ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
      helpText: LocaleKeys.features_care_pickDate.tr(),
    );
    if (picked != null) {
      bloc.add(CareDueDateSet(status.record.item, picked));
    }
  }

  Future<void> _edit(BuildContext context) async {
    final bloc = context.read<CareBloc>();
    final record = await CareItemDialog.show(
      context: context,
      record: status.record,
      odometerTenths: state.odometerTenths,
      doneNowText: state.doneNowText,
    );
    if (record != null) {
      bloc.add(CareRecordSaved(record));
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = status.record.item;
    final c = SaddleColors.of(context);
    final tone = status.urgency.tone;
    final id = 'care_item_${item.name}';
    final used = CareFormat.used(status: status);
    return Semantics(
      identifier: id,
      child: SaddleListTile(
        key: Key(id),
        tone: tone,
        icon: used == null ? item.icon : null,
        leading: used == null
            ? null
            : SaddleProgressRing(
                value: used,
                size: 44,
                strokeWidth: 5,
                tone: tone,
                semanticLabel: item.title,
                child: Icon(item.icon, size: 18, color: tone.foreground(c)),
              ),
        title: item.title,
        subtitle: CareFormat.detail(status: status),
        onTap: () =>
            unawaited(item.byDate ? _pickDate(context) : _edit(context)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: SaddleSpacing.xs,
          children: [
            SaddleStatusBadge(label: status.urgency.label, tone: tone),
            if (item.byDate)
              Semantics(
                identifier: '${id}_date',
                child: SaddleIconButton(
                  key: Key('${id}_date'),
                  variant: SaddleIconButtonVariant.plain,
                  semanticLabel: LocaleKeys.features_care_pickDateLabel.tr(
                    args: [item.title],
                  ),
                  icon: Icons.event_outlined,
                  onPressed: () => unawaited(_pickDate(context)),
                ),
              )
            else
              Semantics(
                identifier: '${id}_done',
                child: SaddleIconButton(
                  key: Key('${id}_done'),
                  variant: SaddleIconButtonVariant.plain,
                  semanticLabel: LocaleKeys.features_care_markDoneLabel.tr(
                    args: [item.title],
                  ),
                  icon: Icons.task_alt,
                  onPressed: state.canMarkDone
                      ? () {
                          unawaited(Haptics.play(SaddleHaptic.success));
                          context.read<CareBloc>().add(CareItemDone(item));
                        }
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
