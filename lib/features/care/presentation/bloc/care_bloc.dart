import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/typedef.dart';
import '../../domain/entities/care_record.dart';
import '../../domain/entities/care_settings.dart';
import '../../domain/entities/fill.dart';
import '../../domain/entities/service_entry.dart';
import '../../domain/enums/care_item.dart';
import '../../domain/params/add_fill_params.dart';
import '../../domain/params/record_service_params.dart';
import '../../domain/usecases/add_fill_use_case.dart';
import '../../domain/usecases/delete_fill_use_case.dart';
import '../../domain/usecases/get_care_settings_use_case.dart';
import '../../domain/usecases/record_service_use_case.dart';
import '../../domain/usecases/save_care_record_use_case.dart';
import '../../domain/usecases/save_care_settings_use_case.dart';
import '../../domain/usecases/update_fill_use_case.dart';
import '../../domain/usecases/watch_care_use_case.dart';
import '../enums/care_view_status.dart';
import 'care_state.dart';

export 'care_state.dart';

part 'care_event.dart';

@injectable
class CareBloc extends Bloc<CareEvent, CareState> {
  CareBloc({
    required WatchCareUseCase watchCare,
    required GetCareSettingsUseCase getSettings,
    required SaveCareSettingsUseCase saveSettings,
    required AddFillUseCase addFill,
    required UpdateFillUseCase updateFill,
    required DeleteFillUseCase deleteFill,
    required SaveCareRecordUseCase saveRecord,
    required RecordServiceUseCase recordService,
    @ignoreParam DateTime Function() now = DateTime.now,
  }) : _watchCare = watchCare,
       _getSettings = getSettings,
       _saveSettings = saveSettings,
       _addFill = addFill,
       _updateFill = updateFill,
       _deleteFill = deleteFill,
       _saveRecord = saveRecord,
       _recordService = recordService,
       super(CareState(now: now)) {
    on<CareStarted>(_start, transformer: restartable());
    on<CareFillAdded>(
      (event, emit) => _mutate(
        emit: emit,
        run: _addFill(params: event.params),
      ),
      transformer: sequential(),
    );
    on<CareFillUpdated>(
      (event, emit) => _mutate(
        emit: emit,
        run: _updateFill(fill: event.fill),
      ),
      transformer: sequential(),
    );
    on<CareFillDeleted>(
      (event, emit) => _mutate(
        emit: emit,
        run: _deleteFill(id: event.id),
      ),
      transformer: sequential(),
    );
    on<CareItemDone>(_done, transformer: sequential());
    on<CareRecordSaved>(
      (event, emit) => _mutate(
        emit: emit,
        run: _saveRecord(record: event.record),
      ),
      transformer: sequential(),
    );
    on<CareDueDateSet>(
      (event, emit) => _mutate(
        emit: emit,
        run: _saveRecord(
          record: state.recordOf(item: event.item).copyWith(due: event.due),
        ),
      ),
      transformer: sequential(),
    );
    on<CareServiceDone>(_serviceDone, transformer: sequential());
    on<CareSettingsChanged>(_settingsChanged, transformer: sequential());
  }

  final WatchCareUseCase _watchCare;
  final GetCareSettingsUseCase _getSettings;
  final SaveCareSettingsUseCase _saveSettings;
  final AddFillUseCase _addFill;
  final UpdateFillUseCase _updateFill;
  final DeleteFillUseCase _deleteFill;
  final SaveCareRecordUseCase _saveRecord;
  final RecordServiceUseCase _recordService;

  Future<void> _start(CareStarted event, Emitter<CareState> emit) async {
    emit(state.copyWith(status: CareViewStatus.loading, failure: null));
    final settings = await _getSettings();
    if (emit.isDone) {
      return;
    }
    emit(
      state.copyWith(
        settings: settings.getRight().toNullable() ?? state.settings,
      ),
    );
    await emit.onEach(
      _watchCare(),
      onData: (snapshot) => emit(
        state.copyWith(
          status: CareViewStatus.ready,
          snapshot: snapshot,
          failure: null,
        ),
      ),
      onError: (error, _) => emit(
        state.copyWith(
          status: state.status.isReady
              ? CareViewStatus.ready
              : CareViewStatus.failure,
          failure: error is Failure ? error : const Failure.unknown(),
        ),
      ),
    );
  }

  Future<void> _done(CareItemDone event, Emitter<CareState> emit) async {
    final odometer = state.odometerTenths;
    if (odometer == null) {
      return;
    }
    final record = state.recordOf(item: event.item);
    await _mutate(
      emit: emit,
      run: _saveRecord(
        record: record.copyWith(
          doneOdometerTenths: odometer,
          everyKm: record.everyKm ?? event.item.defaultEveryKm,
        ),
      ),
    );
  }

  Future<void> _serviceDone(
    CareServiceDone event,
    Emitter<CareState> emit,
  ) async {
    final odometer = state.odometerTenths;
    if (odometer == null) {
      return;
    }
    final result = await _recordService(
      params: RecordServiceParams(
        odometerTenths: odometer,
        date: state.now(),
        items: [
          ...{for (final work in event.entry.work) ?work.careItem},
        ],
      ),
    );
    if (emit.isDone) {
      return;
    }
    final failure = result.getLeft().toNullable();
    emit(
      failure != null
          ? state.copyWith(failure: failure)
          : state.copyWith(
              failure: null,
              serviceRecorded: state.serviceRecorded + 1,
            ),
    );
  }

  Future<void> _settingsChanged(
    CareSettingsChanged event,
    Emitter<CareState> emit,
  ) async {
    final previous = state.settings;
    emit(state.copyWith(settings: event.settings, failure: null));
    final result = await _saveSettings(settings: event.settings);
    final failure = result.getLeft().toNullable();
    if (!emit.isDone && failure != null) {
      emit(state.copyWith(settings: previous, failure: failure));
    }
  }

  Future<void> _mutate({
    required Emitter<CareState> emit,
    required ResultFuture<void> run,
  }) async {
    final result = await run;
    final failure = result.getLeft().toNullable();
    if (!emit.isDone && failure != null) {
      emit(state.copyWith(failure: failure));
    }
  }
}
