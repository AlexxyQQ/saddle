import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../app/router/app_router.gr.dart';
import '../../../../config/constants/gen/locale_keys.g.dart';

enum DashboardTab {
  ride(icon: Icons.two_wheeler_outlined, selectedIcon: Icons.two_wheeler),
  analytics(icon: Icons.route_outlined, selectedIcon: Icons.route),
  care(icon: Icons.build_outlined, selectedIcon: Icons.build);

  const DashboardTab({required this.icon, required this.selectedIcon});

  final IconData icon;
  final IconData selectedIcon;

  String get id => 'dashboard_tab_$name';

  String get label => switch (this) {
    DashboardTab.ride => LocaleKeys.features_dashboard_tabs_ride.tr(),
    DashboardTab.analytics => LocaleKeys.features_dashboard_tabs_analytics.tr(),
    DashboardTab.care => LocaleKeys.features_dashboard_tabs_care.tr(),
  };

  PageRouteInfo<void> get route => switch (this) {
    DashboardTab.ride => const DashboardHomeRoute(),
    DashboardTab.analytics => const AnalyticsRoute(),
    DashboardTab.care => const CareRoute(),
  };
}
