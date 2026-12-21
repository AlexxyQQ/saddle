import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/care/domain/entities/bike_reading.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_settings.dart';
import 'package:saddle/features/care/domain/entities/care_snapshot.dart';
import 'package:saddle/features/care/domain/entities/fill.dart';
import 'package:saddle/features/care/domain/entities/service_entry.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/enums/service_kind.dart';
import 'package:saddle/features/care/domain/enums/service_status.dart';
import 'package:saddle/features/care/domain/enums/service_work.dart';
import 'package:saddle/features/care/domain/params/add_fill_params.dart';
import 'package:saddle/features/care/domain/params/record_service_params.dart';
import 'package:saddle/features/care/domain/usecases/add_fill_use_case.dart';
import 'package:saddle/features/care/domain/usecases/delete_fill_use_case.dart';
import 'package:saddle/features/care/domain/usecases/get_care_settings_use_case.dart';
import 'package:saddle/features/care/domain/usecases/record_service_use_case.dart';
import 'package:saddle/features/care/domain/usecases/save_care_record_use_case.dart';
import 'package:saddle/features/care/domain/usecases/save_care_settings_use_case.dart';
import 'package:saddle/features/care/domain/usecases/update_fill_use_case.dart';
import 'package:saddle/features/care/domain/usecases/watch_care_use_case.dart';
import 'package:saddle/features/care/presentation/bloc/care_bloc.dart';
import 'package:saddle/features/care/presentation/enums/care_view_status.dart';

class MockWatchCare extends Mock implements WatchCareUseCase {}

class MockGetSettings extends Mock implements GetCareSettingsUseCase {}

class MockSaveSettings extends Mock implements SaveCareSettingsUseCase {}

class MockAddFill extends Mock implements AddFillUseCase {}

class MockUpdateFill extends Mock implements UpdateFillUseCase {}

class MockDeleteFill extends Mock implements DeleteFillUseCase {}

class MockSaveRecord extends Mock implements SaveCareRecordUseCase {}

class MockRecordService extends Mock implements RecordServiceUseCase {}

DateTime now() => DateTime(2026, 11, 6);

void main() {
  const failure = Failure(messageKey: 'error.key', type: FailureType.storage);
  const fill = Fill(id: 1, t: 1, odometerTenths: 10, full: true, auto: true);
  const params = AddFillParams(odometerTenths: 10, full: true);
  const snapshot = CareSnapshot(
    fills: [fill],
    reading: BikeReading(t: 0, odometerTenths: 5000),
  );

  late MockWatchCare watchCare;
  late MockGetSettings getSettings;
  late MockSaveSettings saveSettings;
  late MockAddFill addFill;
  late MockUpdateFill updateFill;
  late MockDeleteFill deleteFill;
  late MockSaveRecord saveRecord;
  late MockRecordService recordService;
  late StreamController<CareSnapshot> snapshots;

  setUpAll(() {
    registerFallbackValue(params);
    registerFallbackValue(
      RecordServiceParams(odometerTenths: 0, date: DateTime(2026)),
    );
    registerFallbackValue(fill);
    registerFallbackValue(CareRecord.initial(item: CareItem.brakes));
    registerFallbackValue(const CareSettings());
  });

  setUp(() {
    watchCare = MockWatchCare();
    getSettings = MockGetSettings();
    saveSettings = MockSaveSettings();
    addFill = MockAddFill();
    updateFill = MockUpdateFill();
    deleteFill = MockDeleteFill();
    saveRecord = MockSaveRecord();
    recordService = MockRecordService();
    snapshots = StreamController<CareSnapshot>.broadcast();
    when(() => watchCare()).thenAnswer((_) => snapshots.stream);
    when(
      () => getSettings(),
    ).thenAnswer((_) async => const Right(CareSettings(lowFuelKm: 30)));
    when(
      () => saveSettings(settings: any(named: 'settings')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => addFill(params: any(named: 'params')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => updateFill(fill: any(named: 'fill')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => deleteFill(id: any(named: 'id')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => saveRecord(record: any(named: 'record')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => recordService(params: any(named: 'params')),
    ).thenAnswer((_) async => const Right(null));
  });

  tearDown(() => snapshots.close());

  CareBloc build() => CareBloc(
    watchCare: watchCare,
    getSettings: getSettings,
    saveSettings: saveSettings,
    addFill: addFill,
    updateFill: updateFill,
    deleteFill: deleteFill,
    saveRecord: saveRecord,
    recordService: recordService,
    now: now,
  );

  CareState ready({CareSnapshot data = snapshot}) => CareState(
    status: CareViewStatus.ready,
    snapshot: data,
    settings: const CareSettings(lowFuelKm: 30),
    now: now,
  );

  blocTest<CareBloc, CareState>(
    'start loads settings then streams snapshots',
    build: build,
    act: (bloc) async {
      bloc.add(const CareStarted());
      await pumpEventQueue();
      snapshots.add(snapshot);
    },
    expect: () => [
      const CareState(now: now),
      const CareState(settings: CareSettings(lowFuelKm: 30), now: now),
      ready(),
    ],
  );

  blocTest<CareBloc, CareState>(
    'a stream error before data shows the failure state',
    build: build,
    act: (bloc) async {
      bloc.add(const CareStarted());
      await pumpEventQueue();
      snapshots.addError(failure);
    },
    expect: () => [
      const CareState(now: now),
      const CareState(settings: CareSettings(lowFuelKm: 30), now: now),
      const CareState(
        status: CareViewStatus.failure,
        settings: CareSettings(lowFuelKm: 30),
        failure: failure,
        now: now,
      ),
    ],
  );

  blocTest<CareBloc, CareState>(
    'a stream error after data keeps the list and reports the failure',
    build: build,
    act: (bloc) async {
      bloc.add(const CareStarted());
      await pumpEventQueue();
      snapshots
        ..add(snapshot)
        ..addError(StateError('boom'));
    },
    skip: 3,
    expect: () => [ready().copyWith(failure: const Failure.unknown())],
  );

  blocTest<CareBloc, CareState>(
    'retry after a failure reloads',
    build: build,
    seed: () => const CareState(
      status: CareViewStatus.failure,
      failure: failure,
      now: now,
    ),
    act: (bloc) => bloc.add(const CareStarted()),
    expect: () => [
      const CareState(now: now),
      const CareState(settings: CareSettings(lowFuelKm: 30), now: now),
    ],
  );

  blocTest<CareBloc, CareState>(
    'adding a fill forwards the params',
    build: build,
    act: (bloc) => bloc.add(const CareFillAdded(params)),
    expect: () => <CareState>[],
    verify: (_) => verify(() => addFill(params: params)).called(1),
  );

  blocTest<CareBloc, CareState>(
    'a failed mutation reports the failure',
    setUp: () => when(
      () => addFill(params: any(named: 'params')),
    ).thenAnswer((_) async => const Left(failure)),
    build: build,
    act: (bloc) => bloc.add(const CareFillAdded(params)),
    expect: () => [const CareState(failure: failure, now: now)],
  );

  blocTest<CareBloc, CareState>(
    'updating and deleting fills forward',
    build: build,
    act: (bloc) => bloc
      ..add(CareFillUpdated(fill.copyWith(litres: 4)))
      ..add(const CareFillDeleted(1)),
    verify: (_) {
      verify(() => updateFill(fill: fill.copyWith(litres: 4))).called(1);
      verify(() => deleteFill(id: 1)).called(1);
    },
  );

  blocTest<CareBloc, CareState>(
    'marking an item done stores the current odometer',
    build: build,
    seed: ready,
    act: (bloc) => bloc.add(const CareItemDone(CareItem.airFilter)),
    verify: (_) => verify(
      () => saveRecord(
        record: const CareRecord(
          item: CareItem.airFilter,
          everyKm: 12000,
          doneOdometerTenths: 5000,
        ),
      ),
    ).called(1),
  );

  blocTest<CareBloc, CareState>(
    'marking done without an odometer does nothing',
    build: build,
    act: (bloc) => bloc.add(const CareItemDone(CareItem.airFilter)),
    verify: (_) => verifyNever(() => saveRecord(record: any(named: 'record'))),
  );

  blocTest<CareBloc, CareState>(
    'saving a record and a due date forward',
    build: build,
    seed: ready,
    act: (bloc) => bloc
      ..add(
        const CareRecordSaved(CareRecord(item: CareItem.brakes, everyKm: 5000)),
      )
      ..add(CareDueDateSet(CareItem.puc, DateTime(2027))),
    verify: (_) {
      verify(
        () => saveRecord(
          record: const CareRecord(item: CareItem.brakes, everyKm: 5000),
        ),
      ).called(1);
      verify(
        () => saveRecord(
          record: CareRecord(item: CareItem.puc, due: DateTime(2027)),
        ),
      ).called(1);
    },
  );

  const serviceEntry = ServiceEntry(
    kind: ServiceKind.periodic,
    sequence: 5,
    status: ServiceStatus.soon,
    work: [
      ServiceWork.engineOilChange,
      ServiceWork.airFilterReplace,
      ServiceWork.sparkPlugReplace,
      ServiceWork.brakeCheck,
    ],
    isNext: true,
  );

  blocTest<CareBloc, CareState>(
    'marking a service done records it at the current odometer',
    build: build,
    seed: ready,
    act: (bloc) => bloc.add(const CareServiceDone(serviceEntry)),
    expect: () => [ready().copyWith(serviceRecorded: 1)],
    verify: (_) => verify(
      () => recordService(
        params: RecordServiceParams(
          odometerTenths: 5000,
          date: now(),
          items: const [
            CareItem.engineOil,
            CareItem.airFilter,
            CareItem.sparkPlug,
          ],
        ),
      ),
    ).called(1),
  );

  blocTest<CareBloc, CareState>(
    'a failed service record reports the failure and no success',
    setUp: () => when(
      () => recordService(params: any(named: 'params')),
    ).thenAnswer((_) async => const Left(failure)),
    build: build,
    seed: ready,
    act: (bloc) => bloc.add(const CareServiceDone(serviceEntry)),
    expect: () => [ready().copyWith(failure: failure)],
  );

  blocTest<CareBloc, CareState>(
    'marking a service done without an odometer does nothing',
    build: build,
    act: (bloc) => bloc.add(const CareServiceDone(serviceEntry)),
    expect: () => <CareState>[],
    verify: (_) =>
        verifyNever(() => recordService(params: any(named: 'params'))),
  );

  blocTest<CareBloc, CareState>(
    'settings apply at once and roll back on failure',
    setUp: () => when(
      () => saveSettings(settings: any(named: 'settings')),
    ).thenAnswer((_) async => const Left(failure)),
    build: build,
    act: (bloc) =>
        bloc.add(const CareSettingsChanged(CareSettings(reminders: false))),
    expect: () => [
      const CareState(settings: CareSettings(reminders: false), now: now),
      const CareState(failure: failure, now: now),
    ],
  );
}
