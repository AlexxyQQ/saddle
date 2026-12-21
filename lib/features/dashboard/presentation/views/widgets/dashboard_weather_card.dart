import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/dashboard_weather_cubit.dart';
import 'dashboard_card.dart';
import 'dashboard_card_error.dart';
import 'dashboard_card_skeleton.dart';

class DashboardWeatherCard extends StatelessWidget {
  const DashboardWeatherCard({super.key});

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocBuilder<DashboardWeatherCubit, DashboardWeatherState>(
      builder: (context, state) {
        final Widget card;
        if (state.status.isLoading) {
          card = DashboardCardSkeleton(
            label: state.title,
            detail: state.detail,
          );
        } else if (state.status.canRetry) {
          card = DashboardCardError(
            label: state.title,
            detail: state.detail,
            retryId: 'dashboard_weather_retry',
            icon: state.icon,
            onRetry: () => context.read<DashboardWeatherCubit>().load(),
          );
        } else {
          final live = state.report?.conditions?.temperatureC;
          card = DashboardCard(
            label: state.title,
            value: state.temperature,
            icon: state.icon,
            detail: state.detail,
            number: live?.toDouble(),
            format: (value) => LocaleKeys.features_dashboard_weather_temperature
                .tr(args: ['${value.round()}']),
          );
        }
        return Semantics(
          identifier: 'dashboard_weather',
          liveRegion: true,
          container: true,
          child: KeyedSubtree(
            key: const Key('dashboard_weather'),
            child: SaddleAsyncSwitcher(stateKey: state.status, child: card),
          ),
        );
      },
    );
  }
}
