import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../domain/usecases/connect_vehicle_session_use_case.dart';
import '../../domain/usecases/disconnect_vehicle_session_use_case.dart';
import '../../domain/usecases/get_last_parked_use_case.dart';
import '../../domain/usecases/get_last_telemetry_use_case.dart';
import '../../domain/usecases/get_paired_vehicle_use_case.dart';
import '../../domain/usecases/record_parking_use_case.dart';
import '../../domain/usecases/watch_vehicle_profile_use_case.dart';
import '../../domain/usecases/watch_vehicle_status_use_case.dart';
import '../../domain/usecases/watch_vehicle_telemetry_use_case.dart';
import '../models/range_smoother.dart';
import 'dashboard_state.dart';

export 'dashboard_state.dart';

part 'dashboard_event.dart';

@injectable
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc({
    required GetPairedVehicleUseCase getPairedVehicle,
    required GetLastTelemetryUseCase getLastTelemetry,
    required GetLastParkedUseCase getLastParked,
    required WatchVehicleStatusUseCase watchVehicleStatus,
    required WatchVehicleTelemetryUseCase watchVehicleTelemetry,
    required WatchVehicleProfileUseCase watchVehicleProfile,
    required ConnectVehicleSessionUseCase connectVehicleSession,
    required DisconnectVehicleSessionUseCase disconnectVehicleSession,
    required RecordParkingUseCase recordParking,
    @ignoreParam DateTime Function() now = DateTime.now,
    @ignoreParam Duration rangeHold = RangeSmoother.hold,
  }) : _getPairedVehicle = getPairedVehicle,
       _getLastTelemetry = getLastTelemetry,
       _getLastParked = getLastParked,
       _watchVehicleStatus = watchVehicleStatus,
       _watchVehicleTelemetry = watchVehicleTelemetry,
       _watchVehicleProfile = watchVehicleProfile,
       _connectVehicleSession = connectVehicleSession,
       _disconnectVehicleSession = disconnectVehicleSession,
       _recordParking = recordParking,
       _now = now,
       _rangeHold = rangeHold,
       super(DashboardState(now: now)) {
    on<DashboardStarted>(_start, transformer: restartable());
    on<DashboardConnectionToggled>(_toggle, transformer: droppable());
    on<_ParkingRequested>(_park, transformer: sequential());
    on<_RangeSettled>(_settle);
  }
  final GetPairedVehicleUseCase _getPairedVehicle;
  final GetLastTelemetryUseCase _getLastTelemetry;
  final GetLastParkedUseCase _getLastParked;
  final WatchVehicleStatusUseCase _watchVehicleStatus;
  final WatchVehicleTelemetryUseCase _watchVehicleTelemetry;
  final WatchVehicleProfileUseCase _watchVehicleProfile;
  final ConnectVehicleSessionUseCase _connectVehicleSession;
  final DisconnectVehicleSessionUseCase _disconnectVehicleSession;
  final RecordParkingUseCase _recordParking;
  final DateTime Function() _now;
  final Duration _rangeHold;
  Timer? _settleTimer;
  Future<void> _start(
    DashboardStarted event,
    Emitter<DashboardState> emit,
  ) async {
    emit(state.copyWith(loading: true, failure: null));
    final (paired, last, parked) = await (
      _getPairedVehicle(),
      _getLastTelemetry(),
      _getLastParked(),
    ).wait;
    if (emit.isDone) {
      return;
    }
    final snapshot = last.getRight().toNullable();
    emit(
      state.copyWith(
        loading: false,
        vehicle: paired.getRight().toNullable(),
        telemetry: snapshot?.telemetry,
        lastKnownAt: snapshot?.savedAt,
        parked: parked.getRight().toNullable(),
        failure:
            paired.getLeft().toNullable() ??
            last.getLeft().toNullable() ??
            parked.getLeft().toNullable(),
      ),
    );
    final status = emit.onEach(
      _watchVehicleStatus(),
      onData: (value) {
        final stopped =
            state.status == VehicleLinkStatus.connected &&
            value != VehicleLinkStatus.connected;
        emit(
          state.copyWith(
            status: value,
            smoother: stopped ? const RangeSmoother() : state.smoother,
          ),
        );
        if (stopped) {
          _settleTimer?.cancel();
          add(const _ParkingRequested());
        }
      },
      onError: (error, stackTrace) => AppLogger.warning(
        'Dashboard vehicle status stream failed',
        error: error,
        stackTrace: stackTrace,
      ),
    );
    final telemetry = emit.onEach(
      _watchVehicleTelemetry(),
      onData: (value) => _smooth(
        emit,
        state.copyWith(
          telemetry: state.telemetry?.merge(next: value) ?? value,
          lastKnownAt: null,
        ),
      ),
      onError: (error, stackTrace) => AppLogger.warning(
        'Dashboard telemetry stream failed',
        error: error,
        stackTrace: stackTrace,
      ),
    );
    final profile = emit.onEach(
      _watchVehicleProfile(),
      onData: (value) => _smooth(emit, state.copyWith(profile: value)),
      onError: (error, stackTrace) => AppLogger.warning(
        'Dashboard profile stream failed',
        error: error,
        stackTrace: stackTrace,
      ),
    );
    if (state.vehicle != null &&
        state.status == VehicleLinkStatus.disconnected) {
      add(const DashboardConnectionToggled(connectOnly: true));
    }
    await Future.wait([status, telemetry, profile]);
  }

  void _smooth(Emitter<DashboardState> emit, DashboardState next) {
    if (next.status != VehicleLinkStatus.connected) {
      emit(next);
      return;
    }
    final previous = state.smoother.pendingSince;
    final smoother = next.smoother.feed(
      next: next.liveRange,
      now: _now(),
      hold: _rangeHold,
    );
    emit(next.copyWith(smoother: smoother));
    if (!smoother.settling) {
      _settleTimer?.cancel();
    } else if (smoother.pendingSince != previous) {
      _settleTimer?.cancel();
      _settleTimer = Timer(_rangeHold, () {
        if (!isClosed) {
          add(const _RangeSettled());
        }
      });
    }
  }

  void _settle(_RangeSettled event, Emitter<DashboardState> emit) =>
      emit(state.copyWith(smoother: state.smoother.settle()));

  @override
  Future<void> close() {
    _settleTimer?.cancel();
    return super.close();
  }

  Future<void> _toggle(
    DashboardConnectionToggled event,
    Emitter<DashboardState> emit,
  ) async {
    if (state.loading ||
        event.connectOnly && state.status != VehicleLinkStatus.disconnected) {
      return;
    }
    if (!event.connectOnly && state.failure != null) {
      emit(state.copyWith(failure: null));
    }
    final result = await (state.status == VehicleLinkStatus.disconnected
        ? _connectVehicleSession()
        : _disconnectVehicleSession());
    final failure = result.getLeft().toNullable();
    if (!emit.isDone && failure != null) {
      emit(state.copyWith(failure: failure));
    }
  }

  Future<void> _park(
    _ParkingRequested event,
    Emitter<DashboardState> emit,
  ) async {
    final result = await _recordParking();
    if (!emit.isDone) {
      emit(
        result.fold(
          (error) => state.copyWith(failure: error),
          (spot) => state.copyWith(parked: spot),
        ),
      );
    }
  }
}
