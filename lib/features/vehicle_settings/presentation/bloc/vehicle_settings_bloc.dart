import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/services/vehicle/domain/enums/display_pin.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../../domain/entities/vehicle_settings.dart';
import '../../domain/usecases/get_vehicle_settings_use_case.dart';
import '../../domain/usecases/save_vehicle_settings_use_case.dart';
import '../../domain/usecases/send_vehicle_settings_use_case.dart';
import '../../domain/usecases/watch_vehicle_display_info_use_case.dart';
import '../enums/vehicle_settings_status.dart';
import 'vehicle_settings_state.dart';

export 'vehicle_settings_state.dart';

part 'vehicle_settings_event.dart';

@injectable
class VehicleSettingsBloc
    extends Bloc<VehicleSettingsEvent, VehicleSettingsState> {
  VehicleSettingsBloc({
    required GetVehicleSettingsUseCase getVehicleSettings,
    required SaveVehicleSettingsUseCase saveVehicleSettings,
    required SendVehicleSettingsUseCase sendVehicleSettings,
    required WatchVehicleDisplayInfoUseCase watchVehicleDisplayInfo,
  }) : _getVehicleSettings = getVehicleSettings,
       _saveVehicleSettings = saveVehicleSettings,
       _sendVehicleSettings = sendVehicleSettings,
       _watchVehicleDisplayInfo = watchVehicleDisplayInfo,
       super(const VehicleSettingsState()) {
    on<VehicleSettingsStarted>(_start, transformer: restartable());
    on<VehicleSettingsModelPicked>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => event.model == null && settings.detected
            ? settings
            : settings.copyWith(model: event.model, detected: false),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsRiderNameChanged>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(riderName: event.value),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsLineOneChanged>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(lineOne: event.value),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsLineTwoChanged>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(lineTwo: event.value),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsPinnedDisplayChanged>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(pinnedDisplay: event.pin),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsOverspeedToggled>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(
          overspeedKmh: event.enabled
              ? settings.overspeedKmh ?? VehicleSettings.defaultOverspeedKmh
              : null,
        ),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsOverspeedChanged>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(overspeedKmh: event.kmh),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsWeatherToggled>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(showWeather: event.enabled),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsPlaceToggled>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(showPlace: event.enabled),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsTurnsToggled>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(showTurns: event.enabled),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsCallerToggled>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(showCaller: event.enabled),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsCallButtonsToggled>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(callButtons: event.enabled),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsRejectSmsToggled>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(rejectSms: event.enabled),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsRejectMessageChanged>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(rejectSmsText: event.value),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsNativeMusicToggled>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(nativeMusic: event.enabled),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsMessageCountsToggled>(
      (event, emit) => _edit(
        emit: emit,
        change: (settings) => settings.copyWith(messageCounts: event.enabled),
      ),
      transformer: sequential(),
    );
    on<VehicleSettingsSendRequested>(_send, transformer: droppable());
  }

  final GetVehicleSettingsUseCase _getVehicleSettings;
  final SaveVehicleSettingsUseCase _saveVehicleSettings;
  final SendVehicleSettingsUseCase _sendVehicleSettings;
  final WatchVehicleDisplayInfoUseCase _watchVehicleDisplayInfo;

  Future<void> _start(
    VehicleSettingsStarted event,
    Emitter<VehicleSettingsState> emit,
  ) async {
    emit(state.copyWith(status: VehicleSettingsStatus.loading, failure: null));
    final result = await _getVehicleSettings();
    if (emit.isDone) {
      return;
    }
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: VehicleSettingsStatus.failure,
          failure: failure,
        ),
        (settings) => state.copyWith(
          status: settings == null
              ? VehicleSettingsStatus.empty
              : VehicleSettingsStatus.ready,
          settings: settings,
        ),
      ),
    );
    if (!state.status.isReady) {
      return;
    }
    await emit.onEach(
      _watchVehicleDisplayInfo(),
      onData: (info) => emit(state.copyWith(info: info)),
    );
  }

  Future<void> _edit({
    required Emitter<VehicleSettingsState> emit,
    required VehicleSettings Function(VehicleSettings settings) change,
  }) async {
    final current = state.settings;
    if (current == null) {
      return;
    }
    final next = change(current);
    if (next == current) {
      return;
    }
    emit(state.copyWith(settings: next, sent: false, failure: null));
    final result = await _saveVehicleSettings(settings: next);
    final failure = result.getLeft().toNullable();
    if (!emit.isDone && failure != null) {
      emit(state.copyWith(failure: failure));
    }
  }

  Future<void> _send(
    VehicleSettingsSendRequested event,
    Emitter<VehicleSettingsState> emit,
  ) async {
    final settings = state.settings;
    if (settings == null) {
      return;
    }
    emit(state.copyWith(sending: true, sent: false, failure: null));
    final result = await _sendVehicleSettings(settings: settings);
    if (emit.isDone) {
      return;
    }
    emit(
      result.fold(
        (failure) => state.copyWith(sending: false, failure: failure),
        (_) => state.copyWith(sending: false, sent: true),
      ),
    );
  }
}
