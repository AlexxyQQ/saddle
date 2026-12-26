import '../../../domain/entities/track_records.dart';

abstract interface class ITrackRecordsDataSource {
  TrackRecords read({required String address});

  Future<void> write({required String address, required TrackRecords records});
}
