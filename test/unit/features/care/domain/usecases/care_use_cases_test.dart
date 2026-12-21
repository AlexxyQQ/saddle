import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/care/domain/entities/care_alert.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_settings.dart';
import 'package:saddle/features/care/domain/entities/care_snapshot.dart';
import 'package:saddle/features/care/domain/entities/fill.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/params/add_fill_params.dart';
import 'package:saddle/features/care/domain/params/record_service_params.dart';
import 'package:saddle/features/care/domain/repositories/care_repository.dart';
import 'package:saddle/features/care/domain/services/care_monitor.dart';
import 'package:saddle/features/care/domain/usecases/add_fill_use_case.dart';
import 'package:saddle/features/care/domain/usecases/delete_fill_use_case.dart';
import 'package:saddle/features/care/domain/usecases/get_care_settings_use_case.dart';
import 'package:saddle/features/care/domain/usecases/record_service_use_case.dart';
import 'package:saddle/features/care/domain/usecases/save_care_record_use_case.dart';
import 'package:saddle/features/care/domain/usecases/save_care_settings_use_case.dart';
import 'package:saddle/features/care/domain/usecases/start_care_monitor_use_case.dart';
import 'package:saddle/features/care/domain/usecases/update_fill_use_case.dart';
import 'package:saddle/features/care/domain/usecases/watch_care_alerts_use_case.dart';
import 'package:saddle/features/care/domain/usecases/watch_care_use_case.dart';

class MockRepository extends Mock implements ICareRepository {}

class MockMonitor extends Mock implements ICareMonitor {}

void main() {
  const failure = Failure(messageKey: 'error.key', type: FailureType.storage);
  const fill = Fill(id: 1, t: 1, odometerTenths: 10, full: true, auto: false);
  const params = AddFillParams(odometerTenths: 10, full: true);
  final record = CareRecord.initial(item: CareItem.brakes);

  late MockRepository repository;
  late MockMonitor monitor;

  setUp(() {
    repository = MockRepository();
    monitor = MockMonitor();
  });

  test('WatchCareUseCase forwards the repository stream', () async {
    when(
      () => repository.watch(),
    ).thenAnswer((_) => Stream.value(const CareSnapshot()));
    expect(
      await WatchCareUseCase(repository: repository)().first,
      const CareSnapshot(),
    );
  });

  test('AddFillUseCase forwards params', () async {
    when(
      () => repository.addFill(params: params),
    ).thenAnswer((_) async => const Right(null));
    expect(
      await AddFillUseCase(repository: repository)(params: params),
      const Right<Failure, void>(null),
    );
  });

  test('UpdateFillUseCase forwards the fill and its failure', () async {
    when(
      () => repository.updateFill(fill: fill),
    ).thenAnswer((_) async => const Left(failure));
    expect(
      await UpdateFillUseCase(repository: repository)(fill: fill),
      const Left<Failure, void>(failure),
    );
  });

  test('DeleteFillUseCase forwards the id', () async {
    when(
      () => repository.deleteFill(id: 4),
    ).thenAnswer((_) async => const Right(null));
    await DeleteFillUseCase(repository: repository)(id: 4);
    verify(() => repository.deleteFill(id: 4)).called(1);
  });

  test('RecordServiceUseCase forwards the params and failure', () async {
    final service = RecordServiceParams(
      odometerTenths: 100,
      date: DateTime(2026),
      items: const [CareItem.engineOil],
    );
    when(
      () => repository.recordService(params: service),
    ).thenAnswer((_) async => const Left(failure));
    expect(
      await RecordServiceUseCase(repository: repository)(params: service),
      const Left<Failure, void>(failure),
    );
  });

  test('SaveCareRecordUseCase forwards the record', () async {
    when(
      () => repository.saveRecord(record: record),
    ).thenAnswer((_) async => const Right(null));
    await SaveCareRecordUseCase(repository: repository)(record: record);
    verify(() => repository.saveRecord(record: record)).called(1);
  });

  test('GetCareSettingsUseCase returns the settings', () async {
    when(
      () => repository.settings(),
    ).thenAnswer((_) async => const Right(CareSettings(lowFuelKm: 30)));
    expect(
      (await GetCareSettingsUseCase(
        repository: repository,
      )()).getRight().toNullable(),
      const CareSettings(lowFuelKm: 30),
    );
  });

  test('SaveCareSettingsUseCase forwards the settings', () async {
    const settings = CareSettings(reminders: false);
    when(
      () => repository.saveSettings(settings: settings),
    ).thenAnswer((_) async => const Right(null));
    await SaveCareSettingsUseCase(repository: repository)(settings: settings);
    verify(() => repository.saveSettings(settings: settings)).called(1);
  });

  test('StartCareMonitorUseCase starts the monitor', () {
    StartCareMonitorUseCase(monitor: monitor)();
    verify(() => monitor.start()).called(1);
  });

  test('WatchCareAlertsUseCase forwards the monitor alerts', () async {
    const alert = CareAlert.lowFuel(rangeKm: 20);
    when(() => monitor.alerts).thenAnswer((_) => Stream.value(alert));
    expect(await WatchCareAlertsUseCase(monitor: monitor)().first, alert);
  });
}
