import '../../../../core/error/typedef.dart';
import '../entities/care_record.dart';
import '../entities/care_settings.dart';
import '../entities/care_snapshot.dart';
import '../entities/fill.dart';
import '../params/add_fill_params.dart';
import '../params/record_service_params.dart';

abstract interface class ICareRepository {
  Stream<CareSnapshot> watch();

  ResultFuture<void> addFill({required AddFillParams params});

  ResultFuture<void> updateFill({required Fill fill});

  ResultFuture<void> deleteFill({required int id});

  ResultFuture<void> saveRecord({required CareRecord record});

  ResultFuture<void> recordService({required RecordServiceParams params});

  ResultFuture<CareSettings> settings();

  ResultFuture<void> saveSettings({required CareSettings settings});
}
