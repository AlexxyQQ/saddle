import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../domain/enums/ride_period.dart';
import '../../bloc/analytics_bloc.dart';
import '../../enums/ride_period_content.dart';

class AnalyticsPeriodSelector extends StatelessWidget {
  const AnalyticsPeriodSelector({required this.period, super.key});

  final RidePeriod period;

  @override
  Widget build(BuildContext context) => SaddleSegmentedControl<RidePeriod>(
    key: const Key('analytics_period'),
    keyPrefix: 'analytics_period',
    segments: [
      for (final value in RidePeriod.values)
        SaddleSegment(value: value, label: value.label),
    ],
    selected: period,
    onChanged: (value) =>
        context.read<AnalyticsBloc>().add(AnalyticsPeriodChanged(value)),
  );
}
