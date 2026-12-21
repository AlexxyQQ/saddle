import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/care_bloc.dart';
import '../widgets/widgets_exports.dart';

class CareScreen extends StatelessWidget {
  const CareScreen({super.key});

  static const double _maxWidth = 1080;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return BlocListener<CareBloc, CareState>(
      listenWhen: (previous, current) =>
          previous.serviceRecorded != current.serviceRecorded,
      listener: (context, state) {
        unawaited(Haptics.play(SaddleHaptic.success));
        SaddleToast.show(
          context,
          message: LocaleKeys.features_care_guide_recorded.tr(),
          tone: SaddleTone.success,
          icon: Icons.task_alt,
        );
      },
      child: BlocConsumer<CareBloc, CareState>(
        listenWhen: (previous, current) =>
            current.status.isReady &&
            current.failure != null &&
            previous.failure != current.failure,
        listener: (context, state) {
          unawaited(Haptics.play(SaddleHaptic.error));
          SaddleToast.show(
            context,
            message: state.errorText!,
            tone: SaddleTone.danger,
            icon: Icons.error_outline_rounded,
          );
        },
        builder: (context, state) => SaddleLargeTitleScaffold(
          title: LocaleKeys.features_care_title.tr(),
          slivers: [
            SliverToBoxAdapter(
              child: Semantics(
                identifier: 'care_title',
                container: true,
                header: true,
                label: LocaleKeys.features_care_title.tr(),
                child: const SizedBox(key: Key('care_title'), height: 1),
              ),
            ),
            SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: CareBody(state: state.copyWith(locale: locale)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
