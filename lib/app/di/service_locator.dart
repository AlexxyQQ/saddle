import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'service_locator.config.dart';

@InjectableInit(initializerName: 'initGetIt')
Future<void> configureInjection({required GetIt locator}) async {
  await locator.initGetIt();
}
