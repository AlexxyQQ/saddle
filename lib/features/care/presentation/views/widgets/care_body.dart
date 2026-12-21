import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/care_bloc.dart';
import '../../enums/care_view_status.dart';
import 'care_content.dart';
import 'care_skeleton.dart';

class CareBody extends StatelessWidget {
  const CareBody({required this.state, super.key});

  static const double _stateHeight = 420;

  final CareState state;

  @override
  Widget build(BuildContext context) => SaddleAsyncSwitcher(
    stateKey: state.status,
    child: switch (state.status) {
      CareViewStatus.loading => Semantics(
        label: LocaleKeys.features_care_loading.tr(),
        liveRegion: true,
        child: const ExcludeSemantics(child: CareSkeleton()),
      ),
      CareViewStatus.failure => SizedBox(
        height: _stateHeight,
        child: Semantics(
          identifier: 'care_retry',
          liveRegion: true,
          child: KeyedSubtree(
            key: const Key('care_retry'),
            child: SaddleStateView.error(
              title:
                  state.errorText ??
                  LocaleKeys.common_errors_somethingWentWrong.tr(),
              primaryLabel: LocaleKeys.common_words_retry.tr(),
              onPrimary: () =>
                  context.read<CareBloc>().add(const CareStarted()),
            ),
          ),
        ),
      ),
      CareViewStatus.ready => CareContent(state: state),
    },
  );
}
