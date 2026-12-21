import '../../../domain/entities/bike_reading.dart';
import '../../../domain/entities/care_record.dart';
import '../../../domain/entities/fill.dart';
import '../../../domain/params/add_fill_params.dart';

abstract interface class ICareLocalDataSource {
  Stream<List<Fill>> watchFills({required String? bike});

  Stream<List<CareRecord>> watchRecords({required String? bike});

  Stream<BikeReading?> watchReading({required String? bike});

  Future<List<CareRecord>> records({required String? bike});

  Future<int> addFill({
    required String? bike,
    required AddFillParams params,
    required int t,
  });

  Future<void> updateFill({required Fill fill});

  Future<void> deleteFill({required int id});

  Future<void> saveRecord({required String? bike, required CareRecord record});

  Future<BikeReading?> reading({required String bike});

  Future<void> saveReading({
    required String bike,
    required BikeReading reading,
  });
}
