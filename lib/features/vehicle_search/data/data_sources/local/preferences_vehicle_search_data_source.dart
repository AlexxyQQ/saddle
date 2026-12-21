import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../../core/storage/key_value_stores.dart';
import 'vehicle_search_local_data_source.dart';

@LazySingleton(as: IVehicleSearchLocalDataSource)
class PreferencesVehicleSearchDataSource
    implements IVehicleSearchLocalDataSource {
  PreferencesVehicleSearchDataSource({required IPreferencesStore prefs})
    : _prefs = prefs;

  static const String enabledKey = 'vehicle.search.enabled';
  static const bool defaultEnabled = true;

  final IPreferencesStore _prefs;
  final _changes = StreamController<bool>.broadcast();

  @override
  bool readEnabled() => _prefs.getBool(key: enabledKey) ?? defaultEnabled;

  @override
  Stream<bool> watchEnabled() => Stream.multi((controller) {
    controller.add(readEnabled());
    final sub = _changes.stream.listen(
      controller.add,
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.onCancel = sub.cancel;
  });

  @override
  Future<void> saveEnabled({required bool enabled}) async {
    await _prefs.setBool(key: enabledKey, value: enabled);
    _changes.add(enabled);
  }

  @override
  @override
  @disposeMethod
  Future<void> dispose() => _changes.close();
}
