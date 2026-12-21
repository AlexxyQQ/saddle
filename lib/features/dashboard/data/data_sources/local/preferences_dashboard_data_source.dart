import 'dart:convert';

import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/storage/key_value_stores.dart';
import '../../models/parked_spot_model.dart';
import '../../models/vehicle_telemetry_model.dart';
import 'dashboard_local_data_source.dart';

@LazySingleton(as: IDashboardLocalDataSource)
class PreferencesDashboardDataSource implements IDashboardLocalDataSource {
  const PreferencesDashboardDataSource({required IPreferencesStore prefs})
    : _prefs = prefs;
  final IPreferencesStore _prefs;

  static const String telemetryPrefix = 'dashboard.telemetry.';

  @override
  VehicleTelemetryModel? readTelemetry({required String address}) => _read(
    key: '$telemetryPrefix$address',
    decode: VehicleTelemetryModel.fromJson,
  );

  @override
  Future<void> saveTelemetry({
    required String address,
    required VehicleTelemetryModel model,
  }) => _prefs.setString(
    key: '$telemetryPrefix$address',
    value: jsonEncode(model.toJson()),
  );

  @override
  Future<void> clearTelemetry({required String address}) =>
      _prefs.remove(key: '$telemetryPrefix$address');

  @override
  ParkedSpotModel? readParked() =>
      _read(key: 'dashboard.parked', decode: ParkedSpotModel.fromJson);

  @override
  Future<void> saveParked({required ParkedSpotModel model}) => _prefs.setString(
    key: 'dashboard.parked',
    value: jsonEncode(model.toJson()),
  );

  T? _read<T>({
    required String key,
    required T Function(Map<String, dynamic>) decode,
  }) {
    final value = _prefs.getString(key: key);
    if (value == null) {
      return null;
    }
    try {
      return decode(jsonDecode(value) as Map<String, dynamic>);
    } catch (error) {
      throw StorageException(cause: error);
    }
  }
}
