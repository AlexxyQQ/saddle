import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../features/app_settings/presentation/bloc/locale_cubit.dart';
import '../features/crash_alert/presentation/notifiers/crash_alert_notifier.dart';
import '../features/crash_alert/presentation/views/widgets/widgets_exports.dart';
import 'composition/dashboard_composition.dart';
import 'composition/vehicle_settings_composition.dart';
import 'providers/global_bloc_providers.dart';
import 'theme/app_theme.dart';

class App extends StatefulWidget {
  const App({
    required this.router,
    required this.navigatorObservers,
    super.key,
  });

  final RootStackRouter router;

  final NavigatorObserversBuilder navigatorObservers;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final RouterConfig<UrlState> _routerConfig = widget.router.config(
    navigatorObservers: widget.navigatorObservers,
  );

  @override
  void initState() {
    super.initState();
    context.read<GetIt>()<CrashAlertNotifier>().refreshTexts();
  }

  @override
  Widget build(BuildContext context) {
    return GlobalBlocProvider(
      child: BlocListener<LocaleCubit, LocaleState>(
        listenWhen: (previous, current) =>
            previous.currentLocale != current.currentLocale,
        listener: (context, state) async {
          await context.setLocale(state.currentLocale);
          if (context.mounted) {
            context.read<GetIt>()<CrashAlertNotifier>().refreshTexts();
          }
        },
        child: DashboardComposition(
          child: VehicleSettingsComposition(
            child: MaterialApp.router(
              debugShowCheckedModeBanner: false,
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              routerConfig: _routerConfig,
              builder: (context, child) => CrashAlertOverlay(
                child: ColoredBox(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
