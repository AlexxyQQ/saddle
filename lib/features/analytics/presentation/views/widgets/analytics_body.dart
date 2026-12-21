import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../bloc/analytics_bloc.dart';
import '../../enums/analytics_view_status.dart';
import 'analytics_content.dart';
import 'analytics_error_view.dart';
import 'analytics_loading.dart';

class AnalyticsBody extends StatelessWidget {
  const AnalyticsBody({required this.state, super.key});

  final AnalyticsState state;

  @override
  Widget build(BuildContext context) => SaddleAsyncSwitcher(
    stateKey: state.status,
    child: switch (state.status) {
      AnalyticsViewStatus.loading => const AnalyticsLoading(
        key: Key('analytics_loader'),
      ),
      AnalyticsViewStatus.failure => SizedBox(
        height: 420,
        child: AnalyticsErrorView(
          message: state.errorText,
          retryId: 'analytics_retry',
          onRetry: () =>
              context.read<AnalyticsBloc>().add(const AnalyticsStarted()),
        ),
      ),
      AnalyticsViewStatus.ready => AnalyticsContent(state: state),
    },
  );
}
