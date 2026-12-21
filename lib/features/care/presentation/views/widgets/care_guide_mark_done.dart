import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/presentation_exports.dart';
import '../../../domain/entities/service_entry.dart';
import '../../bloc/care_bloc.dart';
import '../../formatters/service_guide_format.dart';

class CareGuideMarkDone extends StatelessWidget {
  const CareGuideMarkDone({
    required this.state,
    required this.entry,
    required this.id,
    super.key,
  });

  final CareState state;
  final ServiceEntry entry;
  final String id;

  Future<void> _confirm(BuildContext context) async {
    final bloc = context.read<CareBloc>();
    final odometer = state.suggestedOdometerKm;
    final confirmed = await ModalService.showPopup<bool>(
      context: context,
      builder: (_) => AppConfirmDialog(
        title: LocaleKeys.features_care_guide_confirmTitle.tr(),
        message: LocaleKeys.features_care_guide_confirmMessage.tr(
          args: [
            ServiceGuideFormat.title(entry: entry),
            ServiceGuideFormat.number(
              value: odometer?.floor() ?? 0,
              locale: state.locale,
            ),
          ],
        ),
        confirmLabel: LocaleKeys.features_care_markDone.tr(),
        confirmId: '${id}_confirm',
      ),
    );
    if (confirmed ?? false) {
      bloc.add(CareServiceDone(entry));
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = ServiceGuideFormat.title(entry: entry);
    return Semantics(
      identifier: id,
      child: SaddleButton(
        key: Key(id),
        label: LocaleKeys.features_care_guide_markDone.tr(),
        semanticLabel: LocaleKeys.features_care_guide_markDoneLabel.tr(
          args: [title],
        ),
        icon: Icons.task_alt,
        onPressed: state.canMarkServiceDone
            ? () => unawaited(_confirm(context))
            : null,
      ),
    );
  }
}
