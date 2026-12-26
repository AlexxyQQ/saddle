import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../../domain/entities/crash_alert_settings.dart';
import '../../domain/params/add_contact_params.dart';
import '../../domain/usecases/add_emergency_contact_use_case.dart';
import '../../domain/usecases/remove_emergency_contact_use_case.dart';
import '../../domain/usecases/set_crash_alert_enabled_use_case.dart';
import '../../domain/usecases/start_crash_test_use_case.dart';
import '../../domain/usecases/watch_crash_alert_settings_use_case.dart';
import 'crash_alert_state.dart';

export 'crash_alert_state.dart';

@injectable
class CrashAlertCubit extends Cubit<CrashAlertState> {
  CrashAlertCubit({
    required WatchCrashAlertSettingsUseCase watchSettings,
    required SetCrashAlertEnabledUseCase setEnabled,
    required AddEmergencyContactUseCase addContact,
    required RemoveEmergencyContactUseCase removeContact,
    required StartCrashTestUseCase startTest,
  }) : _watchSettings = watchSettings,
       _setEnabled = setEnabled,
       _addContact = addContact,
       _removeContact = removeContact,
       _startTest = startTest,
       super(const CrashAlertState());

  final WatchCrashAlertSettingsUseCase _watchSettings;
  final SetCrashAlertEnabledUseCase _setEnabled;
  final AddEmergencyContactUseCase _addContact;
  final RemoveEmergencyContactUseCase _removeContact;
  final StartCrashTestUseCase _startTest;
  StreamSubscription<CrashAlertSettings>? _settings;

  void start() {
    _settings ??= _watchSettings().listen((settings) {
      if (!isClosed) {
        emit(state.copyWith(loading: false, settings: settings));
      }
    });
  }

  Future<void> setEnabled({required bool enabled}) =>
      _save(() => _setEnabled(enabled: enabled));

  Future<void> addContact({required String name, required String number}) =>
      _save(
        () => _addContact(
          params: AddContactParams(name: name, number: number),
        ),
      );

  Future<void> removeContact({required String id}) =>
      _save(() => _removeContact(id: id));

  Future<void> test() => _startTest();

  Future<void> _save(ResultFuture<void> Function() action) async {
    emit(state.copyWith(saving: true, failure: null));
    final result = await action();
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        saving: false,
        failure: result.fold((failure) => failure, (_) => null),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _settings?.cancel();
    return super.close();
  }
}
