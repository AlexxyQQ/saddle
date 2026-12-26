import 'dart:convert';

import 'package:injectable/injectable.dart';

import '../../../../../core/services/logger/data/app_logger.dart';
import '../../../../../core/storage/key_value_stores.dart';
import '../../../domain/entities/track_records.dart';
import '../../models/track_records_model.dart';
import 'track_records_data_source.dart';

@LazySingleton(as: ITrackRecordsDataSource)
class PreferencesTrackRecordsDataSource implements ITrackRecordsDataSource {
  const PreferencesTrackRecordsDataSource({required IPreferencesStore prefs})
    : _prefs = prefs;

  static const String keyPrefix = 'vehicleStatus.records.';

  final IPreferencesStore _prefs;

  @override
  TrackRecords read({required String address}) {
    final raw = _prefs.getString(key: '$keyPrefix$address');
    if (raw == null) {
      return const TrackRecords();
    }
    try {
      return TrackRecordsModel.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      ).toEntity();
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Saved track records unreadable',
        error: error,
        stackTrace: stack,
      );
      return const TrackRecords();
    }
  }

  @override
  Future<void> write({
    required String address,
    required TrackRecords records,
  }) => _prefs.setString(
    key: '$keyPrefix$address',
    value: jsonEncode(TrackRecordsModel.fromEntity(records: records).toJson()),
  );
}
