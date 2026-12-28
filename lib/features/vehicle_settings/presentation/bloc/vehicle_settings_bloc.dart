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
    on<VehicleSettingsEditEvent>(_onEdit, transformer: sequential());
    on<VehicleSettingsSendRequested>(_send, transformer: droppable());
  }

  final GetVehicleSettingsUseCase _getVehicleSettings;
  final SaveVehicleSettingsUseCase _saveVehicleSettings;
  final SendVehicleSettingsUseCase _sendVehicleSettings;
  final WatchVehicleDisplayInfoUseCase _watchVehicleDisplayInfo;

  Future<void> _onEdit(
    VehicleSettingsEditEvent event,
    Emitter<VehicleSettingsState> emit,
  ) => _edit(
    emit: emit,
    change: (settings) => switch (event) {
      VehicleSettingsModelPicked(:final model) =>
        model == null && settings.detected
            ? settings
            : settings.copyWith(model: model, detected: false),
      VehicleSettingsRiderNameChanged(:final value) => settings.copyWith(
        riderName: value,
      ),
      VehicleSettingsLineOneChanged(:final value) => settings.copyWith(
        lineOne: value,
      ),
      VehicleSettingsLineTwoChanged(:final value) => settings.copyWith(
        lineTwo: value,
      ),
      VehicleSettingsPinnedDisplayChanged(:final pin) => settings.copyWith(
        pinnedDisplay: pin,
      ),
      VehicleSettingsOverspeedToggled(:final enabled) => settings.copyWith(
        overspeedKmh: enabled
            ? settings.overspeedKmh ?? VehicleSettings.defaultOverspeedKmh
            : null,
      ),
      VehicleSettingsOverspeedChanged(:final kmh) => settings.copyWith(
        overspeedKmh: kmh,
      ),
      VehicleSettingsWeatherToggled(:final enabled) => settings.copyWith(
        showWeather: enabled,
      ),
      VehicleSettingsPlaceToggled(:final enabled) => settings.copyWith(
        showPlace: enabled,
      ),
      VehicleSettingsTurnsToggled(:final enabled) => settings.copyWith(
        showTurns: enabled,
      ),
      VehicleSettingsCallerToggled(:final enabled) => settings.copyWith(
        showCaller: enabled,
      ),
      VehicleSettingsCallButtonsToggled(:final enabled) => settings.copyWith(
        callButtons: enabled,
      ),
      VehicleSettingsRejectSmsToggled(:final enabled) => settings.copyWith(
        rejectSms: enabled,
      ),
      VehicleSettingsRejectMessageChanged(:final value) => settings.copyWith(
        rejectSmsText: value,
      ),
      VehicleSettingsNativeMusicToggled(:final enabled) => settings.copyWith(
        nativeMusic: enabled,
      ),
      VehicleSettingsMessageCountsToggled(:final enabled) => settings.copyWith(
        messageCounts: enabled,
      ),
    },
  );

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
