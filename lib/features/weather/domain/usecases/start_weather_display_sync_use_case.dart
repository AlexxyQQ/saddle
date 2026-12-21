import 'package:injectable/injectable.dart';

import '../services/weather_display_sync.dart';

@lazySingleton
class StartWeatherDisplaySyncUseCase {
  const StartWeatherDisplaySyncUseCase({required IWeatherDisplaySync sync})
    : _sync = sync;

  final IWeatherDisplaySync _sync;

  void call() => _sync.start();
}
