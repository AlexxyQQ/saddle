import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/vehicle_search_status.dart';
import '../../domain/usecases/set_vehicle_search_enabled_use_case.dart';
import '../../domain/usecases/watch_vehicle_search_enabled_use_case.dart';
import '../../domain/usecases/watch_vehicle_search_status_use_case.dart';
import 'vehicle_search_state.dart';

export 'vehicle_search_state.dart';

@injectable
class VehicleSearchCubit extends Cubit<VehicleSearchState> {
  VehicleSearchCubit({
    required WatchVehicleSearchEnabledUseCase watchEnabled,
    required WatchVehicleSearchStatusUseCase watchStatus,
    required SetVehicleSearchEnabledUseCase setEnabled,
  }) : _watchEnabled = watchEnabled,
       _watchStatus = watchStatus,
       _setEnabled = setEnabled,
       super(const VehicleSearchState());

  final WatchVehicleSearchEnabledUseCase _watchEnabled;
  final WatchVehicleSearchStatusUseCase _watchStatus;
  final SetVehicleSearchEnabledUseCase _setEnabled;
  StreamSubscription<bool>? _enabled;
  StreamSubscription<VehicleSearchStatus>? _status;

  void start() {
    _enabled ??= _watchEnabled().listen((enabled) {
      if (!isClosed) {
        emit(state.copyWith(enabled: enabled));
      }
    });
    _status ??= _watchStatus().listen((status) {
      if (!isClosed) {
        emit(state.copyWith(status: status));
      }
    });
  }

  Future<void> toggle({required bool enabled}) async {
    if (state.saving) {
      return;
    }
    emit(state.copyWith(enabled: enabled, saving: true, failure: null));
    final result = await _setEnabled(enabled: enabled);
    if (isClosed) {
      return;
    }
    emit(
      result.fold(
        (failure) =>
            state.copyWith(enabled: !enabled, saving: false, failure: failure),
        (_) => state.copyWith(saving: false),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _enabled?.cancel();
    await _status?.cancel();
    return super.close();
  }
}
