import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/care_status.dart';
import '../../enums/care_item_content.dart';
import '../../enums/care_urgency_content.dart';
import '../../formatters/care_format.dart';

class CareGuideDocuments extends StatelessWidget {
  const CareGuideDocuments({required this.documents, super.key});

  final List<CareStatus> documents;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return KeyedSubtree(
      key: const Key('care_guide_documents'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: SaddleSpacing.sm,
        children: [
          Semantics(
            header: true,
            child: Text(
              LocaleKeys.features_care_guide_documentsTitle.tr().toUpperCase(),
              style: t.overline.copyWith(color: c.inkTertiary),
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: SaddleSpacing.md,
              children: [
                for (final status in documents)
                  Expanded(
                    child: Semantics(
                      identifier: 'care_guide_doc_${status.record.item.name}',
                      container: true,
                      label: CareFormat.summary(status: status),
                      child: SaddleCard(
                        key: Key('care_guide_doc_${status.record.item.name}'),
                        tone: status.urgency.tone,
                        padding: const EdgeInsets.all(SaddleSpacing.md),
                        child: ExcludeSemantics(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: SaddleSpacing.xs,
                            children: [
                              Row(
                                spacing: SaddleSpacing.sm,
                                children: [
                                  Icon(
                                    status.record.item.icon,
                                    size: 18,
                                    color: status.urgency.tone.foreground(c),
                                  ),
                                  Expanded(
                                    child: Text(
                                      status.record.item.title,
                                      style: t.callout.copyWith(
                                        color: c.ink,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                CareFormat.detail(status: status),
                                style: t.footnote.copyWith(
                                  color: c.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
