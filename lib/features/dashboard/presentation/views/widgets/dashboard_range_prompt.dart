import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import 'dashboard_settings_link.dart';

class DashboardRangePrompt extends StatelessWidget {
  const DashboardRangePrompt({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return Semantics(
      identifier: 'dashboard_range_setup',
      button: true,
      container: true,
      child: SaddleCard(
        key: const Key('dashboard_range_setup'),
        onTap: () => unawaited(DashboardSettingsLink.open(context)),
        child: Row(
          children: [
            Icon(Icons.local_gas_station_outlined, color: c.accent),
            const SizedBox(width: SaddleSpacing.md),
            Expanded(
              child: Text(
                LocaleKeys.features_dashboard_range_setup.tr(),
                style: t.callout.copyWith(color: c.ink),
              ),
            ),
            const SizedBox(width: SaddleSpacing.sm),
            Icon(
              Icons.chevron_right_rounded,
              color: c.inkTertiary,
              textDirection: Directionality.of(context),
            ),
          ],
        ),
      ),
    );
  }
}
