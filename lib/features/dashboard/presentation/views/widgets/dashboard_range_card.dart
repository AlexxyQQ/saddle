import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/dashboard_state.dart';
import '../../enums/dashboard_status_content.dart';
import 'dashboard_card.dart';

class DashboardRangeCard extends StatelessWidget {
  const DashboardRangeCard({required this.state, super.key});
  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final estimate = state.rangeEstimate;
    final known = estimate != null || state.telemetry?.rangeKm != null;
    final stale = known && !state.status.connected;
    final card = DashboardCard.metric(
      label: LocaleKeys.features_dashboard_range_card.tr(),
      text: state.range,
      live: estimate?.km ?? state.telemetry?.rangeKm,
      format: (value) => LocaleKeys.features_dashboard_distance.tr(
        args: [state.number.format(value)],
      ),
      detail: stale ? LocaleKeys.features_dashboard_range_lastKnown.tr() : '',
      action: estimate != null && estimate.isEstimated
          ? Align(
              alignment: AlignmentDirectional.centerStart,
              child: SaddleStatusBadge(
                key: const Key('dashboard_range_estimated'),
                label: LocaleKeys.features_dashboard_range_estimated.tr(),
              ),
            )
          : null,
    );
    return stale ? Opacity(opacity: .72, child: card) : card;
  }
}
