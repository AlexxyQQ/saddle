import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/care_bloc.dart';
import 'care_guide_entry_tile.dart';

class CareGuideSheet extends StatelessWidget {
  const CareGuideSheet({super.key});

  static Future<void> show({required BuildContext context}) {
    final bloc = context.read<CareBloc>();
    return showSaddleSheet<void>(
      context: context,
      expandable: true,
      builder: (_) =>
          BlocProvider.value(value: bloc, child: const CareGuideSheet()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final locale = Localizations.localeOf(context).toString();
    return BlocBuilder<CareBloc, CareState>(
      builder: (context, bloc) {
        final state = bloc.copyWith(locale: locale);
        final entries = state.servicePlan.entries;
        return KeyedSubtree(
          key: const Key('care_guide_sheet'),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              SaddleSpacing.lg,
              0,
              SaddleSpacing.lg,
              SaddleSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: SaddleSpacing.sm,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    LocaleKeys.features_care_guide_scheduleTitle.tr(),
                    style: t.title2.copyWith(color: c.ink),
                  ),
                ),
                Text(
                  LocaleKeys.features_care_guide_disclaimer.tr(),
                  style: t.footnote.copyWith(color: c.inkTertiary),
                ),
                for (var index = 0; index < entries.length; index++)
                  CareGuideEntryTile(
                    key: ValueKey(
                      '${entries[index].kind.name}_'
                      '${entries[index].sequence}_'
                      '${entries[index].status.isDone}',
                    ),
                    state: state,
                    entry: entries[index],
                    index: index,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
