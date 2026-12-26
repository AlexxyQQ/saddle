import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/crash_alert_status.dart';
import '../../domain/enums/crash_phase.dart';
import '../../domain/usecases/compose_crash_message_use_case.dart';
import '../../domain/usecases/confirm_crash_ok_use_case.dart';
import '../../domain/usecases/dismiss_crash_alert_use_case.dart';
import '../../domain/usecases/watch_crash_alert_status_use_case.dart';
import 'crash_countdown_state.dart';

export 'crash_countdown_state.dart';

@injectable
class CrashCountdownCubit extends Cubit<CrashCountdownState> {
  CrashCountdownCubit({
    required WatchCrashAlertStatusUseCase watchStatus,
    required ConfirmCrashOkUseCase confirmOk,
    required ComposeCrashMessageUseCase composeMessage,
    required DismissCrashAlertUseCase dismiss,
    @ignoreParam int Function()? clock,
    @ignoreParam Duration tick = const Duration(milliseconds: 250),
  }) : _watchStatus = watchStatus,
       _confirmOk = confirmOk,
       _composeMessage = composeMessage,
       _dismiss = dismiss,
       _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch),
       _tick = tick,
       super(const CrashCountdownState());

  final WatchCrashAlertStatusUseCase _watchStatus;
  final ConfirmCrashOkUseCase _confirmOk;
  final ComposeCrashMessageUseCase _composeMessage;
  final DismissCrashAlertUseCase _dismiss;
  final int Function() _clock;
  final Duration _tick;
  StreamSubscription<CrashAlertStatus>? _statuses;
  Timer? _ticker;

  void start() {
    _statuses ??= _watchStatus().listen(_onStatus);
  }

  Future<void> ok() => _confirmOk();

  Future<void> compose() => _composeMessage();

  Future<void> dismiss() => _dismiss();

  void _onStatus(CrashAlertStatus status) {
    if (isClosed) {
      return;
    }
    emit(state.copyWith(status: status, nowMs: _clock()));
    _ticker?.cancel();
    _ticker = status.phase == CrashPhase.counting
        ? Timer.periodic(_tick, (_) {
            if (!isClosed) {
              emit(state.copyWith(nowMs: _clock()));
            }
          })
        : null;
  }

  @override
  Future<void> close() async {
    _ticker?.cancel();
    await _statuses?.cancel();
    return super.close();
  }
}
