import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/care_bloc.dart';
import '../../formatters/care_format.dart';

class CareMileageCard extends StatelessWidget {
  const CareMileageCard({required this.state, super.key});

  final CareState state;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final average = state.averageKmpl;
    final lines = [state.lastMileageText, state.costText].nonNulls;
    return KeyedSubtree(
      key: const Key('care_mileage'),
      child: SaddleCard(
        tone: SaddleTone.accent,
        padding: const EdgeInsets.all(SaddleSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: SaddleSpacing.xs,
          children: [
            Semantics(
              header: true,
              child: Text(
                LocaleKeys.features_care_mileageTitle.tr(),
                style: t.overline.copyWith(color: c.accent),
              ),
            ),
            if (average == null)
              Text(
                state.mileageText,
                style: t.body.copyWith(color: c.inkSecondary),
              )
            else
              Semantics(
                label: state.mileageText,
                child: ExcludeSemantics(
                  child: AnimatedNumber(
                    value: average,
                    format: (value) => LocaleKeys.features_care_mileageValue.tr(
                      args: [
                        CareFormat.decimal(value: value, locale: state.locale),
                      ],
                    ),
                    style: t.displayXL.copyWith(color: c.ink),
                  ),
                ),
              ),
            for (final line in lines)
              Text(line, style: t.callout.copyWith(color: c.inkSecondary)),
          ],
        ),
      ),
    );
  }
}
