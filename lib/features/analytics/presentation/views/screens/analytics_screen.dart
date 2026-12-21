import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/analytics_bloc.dart';
import '../widgets/widgets_exports.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  static const double _maxWidth = 1200;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return BlocConsumer<AnalyticsBloc, AnalyticsState>(
      listenWhen: (previous, current) =>
          current.status.isReady &&
          current.failure != null &&
          previous.failure != current.failure,
      listener: (context, state) => SaddleToast.show(
        context,
        message: state.errorText!,
        tone: SaddleTone.danger,
      ),
      builder: (context, state) => SaddleLargeTitleScaffold(
        title: LocaleKeys.features_analytics_stats.tr(),
        leading: Semantics(
          identifier: 'analytics_back',
          child: SaddleIconButton(
            key: const Key('analytics_back'),
            variant: SaddleIconButtonVariant.plain,
            icon: Icons.arrow_back_ios_new_rounded,
            semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => unawaited(context.router.maybePop()),
          ),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: Semantics(
              identifier: 'analytics_title',
              header: true,
              child: const SizedBox(key: Key('analytics_title')),
            ),
          ),
          SliverToBoxAdapter(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxWidth),
                child: AnalyticsBody(state: state.copyWith(locale: locale)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
