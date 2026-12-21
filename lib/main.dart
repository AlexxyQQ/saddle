import 'package:auto_route/auto_route.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'app/observers/route_observer.dart';

import 'config/firebase/firebase_options.dart';

import 'core/services/analytics/data/firebase/firebase_analytics_setup.dart';
import 'core/services/firebase/firebase_setup.dart';

Future<void> main() => Bootstrap.run(
  initializers: () async {
    if (await FirebaseSetup.initialize(
      options: () => DefaultFirebaseOptions.currentPlatform,
    )) {
      await FirebaseAnalyticsSetup.configure();
    }
  },

  builder: (locator) => App(
    router: locator<RootStackRouter>(),
    navigatorObservers: () => [locator<AppRouteObserver>()],
  ),
);
