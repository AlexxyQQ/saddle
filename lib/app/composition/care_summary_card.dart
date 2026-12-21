import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/constants/gen/locale_keys.g.dart';
import '../../features/care/presentation/bloc/care_bloc.dart';
import '../../features/dashboard/presentation/views/widgets/widgets_exports.dart';
import '../router/app_router.gr.dart';
import 'care_summary.dart';

class CareSummaryCard extends StatelessWidget {
  const CareSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocBuilder<CareBloc, CareState>(
      builder: (context, state) {
        final summary = CareSummary(state: state);
        return Semantics(
          identifier: 'dashboard_care',
          button: true,
          child: DashboardCard(
            key: const Key('dashboard_care'),
            label: LocaleKeys.features_dashboard_care.tr(),
            value: summary.value,
            icon: Icons.build_outlined,
            detail: summary.detail,
            onTap: () => context.router.navigate(const CareRoute()),
          ),
        );
      },
    );
  }
}
