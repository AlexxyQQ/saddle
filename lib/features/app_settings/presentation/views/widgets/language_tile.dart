import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/locale_cubit.dart';
import '../../enums/language_choice.dart';

class LanguageTile extends StatelessWidget {
  const LanguageTile({super.key});

  static const String segmentsId = 'language_choice';

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final t = SaddleType.of(context);
    final c = SaddleColors.of(context);
    return BlocBuilder<LocaleCubit, LocaleState>(
      builder: (context, state) {
        final selected = LanguageChoice.of(state: state);
        return Padding(
          padding: const EdgeInsets.only(bottom: SaddleSpacing.sectionGap),
          child: SaddleSection(
            title: LocaleKeys.features_appSettings_language_title.tr(),
            bottomGap: 0,
            child: SaddleCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: SaddleSpacing.md,
                children: [
                  Text(
                    LocaleKeys.features_appSettings_language_hint.tr(),
                    style: t.callout.copyWith(color: c.inkSecondary),
                  ),
                  Wrap(
                    spacing: SaddleSpacing.sm,
                    runSpacing: SaddleSpacing.sm,
                    children: [
                      for (final choice in LanguageChoice.values)
                        Semantics(
                          identifier: '${segmentsId}_${choice.name}',
                          selected: choice == selected,
                          button: true,
                          child: SaddleChip(
                            key: Key('${segmentsId}_${choice.name}'),
                            label: choice.label,
                            selected: choice == selected,
                            onSelected: (_) => unawaited(
                              choice.apply(
                                cubit: context.read<LocaleCubit>(),
                                device: SchedulerBinding
                                    .instance
                                    .platformDispatcher
                                    .locale,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
