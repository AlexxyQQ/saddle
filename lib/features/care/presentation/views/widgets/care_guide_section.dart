import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/care_bloc.dart';
import 'care_guide_documents.dart';
import 'care_guide_hero.dart';
import 'care_guide_prompt.dart';
import 'care_guide_sheet.dart';

class CareGuideSection extends StatelessWidget {
  const CareGuideSection({required this.state, super.key});

  final CareState state;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final plan = state.servicePlan;
    final next = plan.next;
    final documents = state.documents;
    return KeyedSubtree(
      key: const Key('care_guide'),
      child: SaddleSection(
        title: LocaleKeys.features_care_guide_title.tr(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SaddleSpacing.md,
          children: [
            if (plan.detailsMissing) const CareGuidePrompt(),
            if (next != null)
              CareGuideHero(
                state: state,
                entry: next,
                onSchedule: () =>
                    unawaited(CareGuideSheet.show(context: context)),
              ),
            if (documents.isNotEmpty) CareGuideDocuments(documents: documents),
            Text(
              LocaleKeys.features_care_guide_disclaimer.tr(),
              style: t.footnote.copyWith(color: c.inkTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
