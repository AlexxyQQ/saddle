import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../enums/dashboard_tab.dart';

class DashboardShell extends StatelessWidget {
  const DashboardShell({super.key});

  static const double railWidth = 600;

  @override
  Widget build(BuildContext context) {
    return AutoTabsRouter(
      routes: [for (final tab in DashboardTab.values) tab.route],
      lazyLoad: false,
      duration: Duration.zero,
      builder: (context, child) {
        final tabs = AutoTabsRouter.of(context);
        Localizations.localeOf(context);
        final destinations = [
          for (final tab in DashboardTab.values)
            SaddleNavDestination(
              id: tab.id,
              icon: tab.icon,
              selectedIcon: tab.selectedIcon,
              label: tab.label,
            ),
        ];
        return LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth >= railWidth) {
              return Scaffold(
                body: Row(
                  children: [
                    SaddleNavRail(
                      key: const Key('dashboard_rail'),
                      destinations: destinations,
                      selectedIndex: tabs.activeIndex,
                      onSelected: tabs.setActiveIndex,
                    ),
                    Expanded(child: child),
                  ],
                ),
              );
            }
            return Scaffold(
              extendBody: true,
              body: child,
              bottomNavigationBar: SaddleNavBar(
                key: const Key('dashboard_navigation_bar'),
                destinations: destinations,
                selectedIndex: tabs.activeIndex,
                onSelected: tabs.setActiveIndex,
              ),
            );
          },
        );
      },
    );
  }
}
