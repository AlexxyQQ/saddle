import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../../../../core/generic/data/async_lock.dart';
import '../../domain/entities/ride_record.dart';
import '../../domain/usecases/delete_ride_use_case.dart';
import '../../domain/usecases/get_ride_detail_use_case.dart';
import '../../domain/usecases/rename_ride_use_case.dart';
import '../../domain/usecases/star_ride_use_case.dart';
import '../enums/ride_detail_status.dart';
import 'ride_detail_state.dart';

export 'ride_detail_state.dart';

part 'ride_detail_event.dart';

@injectable
class RideDetailBloc extends Bloc<RideDetailEvent, RideDetailState> {
  RideDetailBloc({
    required GetRideDetailUseCase getDetail,
    required RenameRideUseCase renameRide,
    required StarRideUseCase starRide,
    required DeleteRideUseCase deleteRide,
  }) : _getDetail = getDetail,
       _renameRide = renameRide,
       _starRide = starRide,
       _deleteRide = deleteRide,
       super(const RideDetailState()) {
    on<RideDetailStarted>(_start, transformer: restartable());
    on<RideDetailRenamed>(_rename, transformer: sequential());
    on<RideDetailStarToggled>(_star, transformer: sequential());
    on<RideDetailDeleted>(_delete, transformer: droppable());
  }

  final GetRideDetailUseCase _getDetail;
  final RenameRideUseCase _renameRide;
  final StarRideUseCase _starRide;
  final DeleteRideUseCase _deleteRide;
  final AsyncLock _mutationLock = AsyncLock();

  Future<void> _start(
    RideDetailStarted event,
    Emitter<RideDetailState> emit,
  ) async {
    emit(
      state.copyWith(
        id: event.id,
        status: RideDetailStatus.loading,
        failure: null,
      ),
    );
    final result = await _getDetail(id: event.id);
    if (emit.isDone) {
      return;
    }
    emit(
      result.fold(
        (failure) =>
            state.copyWith(status: RideDetailStatus.failure, failure: failure),
        (detail) => state.copyWith(
          status: RideDetailStatus.ready,
          detail: detail,
          failure: null,
        ),
      ),
    );
  }

  Future<void> _rename(
    RideDetailRenamed event,
    Emitter<RideDetailState> emit,
  ) => _mutationLock.synchronized(() async {
    final record = state.record;
    if (emit.isDone || record == null) {
      return;
    }
    final trimmed = event.name.trim();
    await _update(
      emit: emit,
      updated: record.copyWith(name: trimmed.isEmpty ? null : trimmed),
      save: () => _renameRide(id: record.id, name: event.name),
    );
  });

  Future<void> _star(
    RideDetailStarToggled event,
    Emitter<RideDetailState> emit,
  ) => _mutationLock.synchronized(() async {
    final record = state.record;
    if (emit.isDone || record == null) {
      return;
    }
    await _update(
      emit: emit,
      updated: record.copyWith(starred: !record.starred),
      save: () => _starRide(id: record.id, starred: !record.starred),
    );
  });

  Future<void> _delete(
    RideDetailDeleted event,
    Emitter<RideDetailState> emit,
  ) async {
    final result = await _deleteRide(id: state.id);
    if (emit.isDone) {
      return;
    }
    emit(
      result.fold(
        (failure) => state.copyWith(failure: failure),
        (_) => state.copyWith(status: RideDetailStatus.deleted, failure: null),
      ),
    );
  }

  Future<void> _update({
    required Emitter<RideDetailState> emit,
    required RideRecord updated,
    required ResultFuture<void> Function() save,
  }) async {
    final detail = state.detail;
    if (detail == null) {
      return;
    }
    emit(
      state.copyWith(detail: detail.copyWith(record: updated), failure: null),
    );
    final result = await save();
    if (emit.isDone) {
      return;
    }
    final failure = result.getLeft().toNullable();
    if (failure != null) {
      emit(state.copyWith(detail: detail, failure: failure));
    }
  }
}
