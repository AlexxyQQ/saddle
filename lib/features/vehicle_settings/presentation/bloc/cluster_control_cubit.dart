import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/cluster_control_info.dart';
import '../../domain/usecases/find_my_vehicle_use_case.dart';
import '../../domain/usecases/set_cluster_brightness_use_case.dart';
import '../../domain/usecases/set_turn_signal_cutoff_use_case.dart';
import '../../domain/usecases/watch_cluster_control_use_case.dart';
import '../enums/cluster_control_action.dart';
import 'cluster_control_state.dart';

export 'cluster_control_state.dart';

@injectable
class ClusterControlCubit extends Cubit<ClusterControlState> {
  ClusterControlCubit({
    required WatchClusterControlUseCase watchClusterControl,
    required FindMyVehicleUseCase findMyVehicle,
    required SetClusterBrightnessUseCase setClusterBrightness,
    required SetTurnSignalCutoffUseCase setTurnSignalCutoff,
  }) : _watchClusterControl = watchClusterControl,
       _findMyVehicle = findMyVehicle,
       _setClusterBrightness = setClusterBrightness,
       _setTurnSignalCutoff = setTurnSignalCutoff,
       super(const ClusterControlState());

  final WatchClusterControlUseCase _watchClusterControl;
  final FindMyVehicleUseCase _findMyVehicle;
  final SetClusterBrightnessUseCase _setClusterBrightness;
  final SetTurnSignalCutoffUseCase _setTurnSignalCutoff;
  StreamSubscription<ClusterControlInfo>? _changes;

  void start() {
    _changes ??= _watchClusterControl().listen((info) {
      if (!isClosed) {
        emit(state.copyWith(info: info));
      }
    });
  }

  Future<void> findMe() async {
    if (!state.canFind) {
      return;
    }
    emit(
      state.copyWith(
        action: ClusterControlAction.finding,
        findSent: false,
        failure: null,
      ),
    );
    final result = await _findMyVehicle();
    if (isClosed) {
      return;
    }
    emit(
      result.fold(
        (failure) =>
            state.copyWith(action: ClusterControlAction.none, failure: failure),
        (started) => state.copyWith(
          action: ClusterControlAction.none,
          findSent: started,
        ),
      ),
    );
  }

  Future<void> setBrightness({required int level}) async {
    if (!state.canChangeLevel) {
      return;
    }
    emit(
      state.copyWith(action: ClusterControlAction.brightness, failure: null),
    );
    final result = await _setClusterBrightness(level: level);
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        action: ClusterControlAction.none,
        failure: result.getLeft().toNullable(),
      ),
    );
  }

  Future<void> setTurnSignalCutoff({required bool enabled}) async {
    if (!state.canChangeCutoff) {
      return;
    }
    emit(state.copyWith(action: ClusterControlAction.cutoff, failure: null));
    final result = await _setTurnSignalCutoff(enabled: enabled);
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        action: ClusterControlAction.none,
        failure: result.getLeft().toNullable(),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }
}
