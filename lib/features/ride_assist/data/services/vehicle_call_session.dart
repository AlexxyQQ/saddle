import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/data/helpers/call_frames.dart';
import '../../../../core/services/vehicle/data/helpers/status_frames.dart';
import '../../../../core/services/vehicle/domain/call_activity.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../../../core/services/vehicle/domain/enums/call_button.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_call_state.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_family.dart';
import '../../../../core/services/vehicle/domain/vehicle_display_settings_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/entities/ride_notice.dart';
import '../../domain/repositories/ride_assist_repository.dart';
import '../../domain/services/call_session.dart';
import '../../domain/services/caller_sharing.dart';

@LazySingleton(as: ICallSession)
class VehicleCallSession implements ICallSession {
  VehicleCallSession({
    required IVehicleLink link,
    required IRideAssistRepository repository,
    required IVehicleDisplaySettingsStore settings,
    required ICallActivity calls,
    required ICallerSharing sharing,
    @ignoreParam Duration smsRetry = defaultSmsRetry,
  }) : _link = link,
       _repository = repository,
       _settings = settings,
       _calls = calls,
       _sharing = sharing,
       _smsRetry = smsRetry;

  static const Duration defaultSmsRetry = Duration(seconds: 1);
  static const Duration lastCallerWindow = Duration(minutes: 2);
  static const int smsAttempts = 5;

  final IVehicleLink _link;
  final IRideAssistRepository _repository;
  final IVehicleDisplaySettingsStore _settings;
  final ICallActivity _calls;
  final ICallerSharing _sharing;
  final Duration _smsRetry;

  StreamSubscription<RideNotice>? _notices;
  StreamSubscription<VehicleTelemetry>? _telemetry;
  Timer? _repeat;
  Timer? _timeout;
  Timer? _idle;
  Timer? _removal;

  String? _trackedCaller;

  String? _shownCaller;

  String? _earlyNotificationCaller;
  List<int>? _frame;
  bool _outgoing = false;
  int? _switch;
  bool _phoneRinging = false;
  bool _phoneInCall = false;
  bool _pushing = false;
  bool _rejectingWithSms = false;
  int _generation = 0;

  String? get caller => _shownCaller;

  bool get ringing =>
      _repeat != null && _calls.state == VehicleCallState.ringing;

  bool get showing => _repeat != null;

  bool get outgoing => _outgoing;

  bool get _namedByPhone =>
      _sharing.current.isActive && _shownCaller == CallFrames.unknownCaller;

  bool get _phoneLive => _phoneRinging || _phoneInCall;

  @override
  void start() {
    if (_notices != null) {
      return;
    }
    _notices = _repository.notices().listen(
      _onNotice,
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Call notices failed',
        error: error,
        stackTrace: stack,
      ),
    );
    _telemetry = _link.telemetry.listen(
      _onTelemetry,
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Call telemetry failed',
        error: error,
        stackTrace: stack,
      ),
    );
  }

  @override
  Future<void> stop() async {
    _generation++;
    _stopRinging();
    _idle?.cancel();
    _idle = null;
    _removal?.cancel();
    _removal = null;
    _trackedCaller = null;
    _shownCaller = null;
    _earlyNotificationCaller = null;
    _frame = null;
    _outgoing = false;
    _switch = null;
    _phoneRinging = false;
    _phoneInCall = false;
    _pushing = false;
    _rejectingWithSms = false;
    final notices = _notices?.cancel();
    final telemetry = _telemetry?.cancel();
    _notices = null;
    _telemetry = null;
    await notices;
    await telemetry;
  }

  void _onNotice(RideNotice notice) {
    if (notice
        case RideIncomingCallNotice() ||
            RideCallActiveNotice() ||
            RidePhoneRingingNotice() ||
            RidePhoneOffhookNotice()) {
      _removal?.cancel();
      _removal = null;
    }
    switch (notice) {
      case RideIncomingCallNotice(:final caller):
        onIncomingCall(caller: caller);
      case RideCallActiveNotice(:final caller):
        unawaited(onCallActive(caller: caller));
      case RideCallEndedNotice():
        if (!_phoneLive) {
          _removal?.cancel();
          _removal = Timer(
            CallFrames.removalGrace,
            () => unawaited(onCallEnded()),
          );
        }
      case RidePhoneRingingNotice(:final number, :final name):
        _phoneRinging = true;
        _cancelLimit();
        onPhoneRinging(number: number, name: name);
      case RidePhoneOffhookNotice(:final outgoing, :final number, :final name):
        _phoneRinging = false;
        _phoneInCall = true;
        _cancelLimit();
        if (outgoing) {
          onOutgoingCall(number: number, name: name);
        } else if (_trackedCaller == null) {
          unawaited(onCallUnderWay(number: number, name: name));
        } else {
          unawaited(onCallActive(caller: name));
        }
      case RidePhoneIdleNotice():
        _earlyNotificationCaller = null;
        if (_phoneLive) {
          _phoneRinging = false;
          _phoneInCall = false;
          unawaited(onCallEnded());
        }
      case RideNavigationNotice() ||
          RideNavigationRemovedNotice() ||
          RideNavigationEndedNotice() ||
          RideMessageCountsNotice() ||
          RideSmsReceivedNotice():
        break;
    }
  }

  void onPhoneRinging({required String? number, String? name}) {
    final caller = CallFrames.label(
      name: name,
      number: number,
      fallback: CallFrames.unknownCaller,
    );
    if (_repeat != null || _shownCaller != null) {
      _upgradeLabel(label: caller);
      return;
    }
    onIncomingCall(caller: caller);
  }

  void onIncomingCall({required String caller}) {
    if (_calls.state == VehicleCallState.accepted && _shownCaller == caller) {
      return;
    }
    _trackedCaller = caller;
    _outgoing = false;
    if (ringing && _shownCaller == caller) {
      return;
    }
    _stopRinging();
    _idle?.cancel();
    _idle = null;
    if (!_readSettings().showCaller) {
      return;
    }
    _shownCaller = caller;
    _calls.update(state: VehicleCallState.ringing);
    _show(
      caller: caller,
      every: CallFrames.repeat,
      limit: _phoneLive ? null : CallFrames.maxRinging,
    );
  }

  void onOutgoingCall({required String? number, String? name}) {
    if (_trackedCaller != null && !_outgoing) {
      unawaited(onCallActive(caller: name));
      return;
    }
    final callee = CallFrames.label(
      name: name ?? _earlyNotificationCaller,
      number: number,
      fallback: CallFrames.outgoingCall,
    );
    if (_outgoing) {
      _upgradeLabel(label: callee);
      return;
    }
    _trackedCaller = callee;
    _outgoing = true;
    _stopRinging();
    _idle?.cancel();
    _idle = null;
    if (!_readSettings().showCaller) {
      return;
    }
    _shownCaller = callee;
    _calls.update(state: VehicleCallState.ringing);
    _show(caller: callee, every: CallFrames.repeat);
  }

  Future<void> onCallUnderWay({required String? number, String? name}) async {
    final caller = CallFrames.label(
      name: name ?? _earlyNotificationCaller,
      number: number,
      fallback: CallFrames.unknownCaller,
    );
    _trackedCaller = caller;
    _outgoing = false;
    _idle?.cancel();
    _idle = null;
    if (!_readSettings().showCaller) {
      return;
    }
    await _answered(caller: caller);
  }

  Future<void> onCallActive({required String? caller}) async {
    final named = caller != null && caller.trim().isNotEmpty ? caller : null;
    if (_outgoing) {
      if (named != null) {
        _upgradeLabel(label: named);
      }
      return;
    }
    if (_trackedCaller == null) {
      _earlyNotificationCaller = named ?? _earlyNotificationCaller;
      return;
    }
    if (_calls.state == VehicleCallState.accepted) {
      if (named != null) {
        _upgradeLabel(label: named);
      }
      return;
    }
    final shown = named ?? _trackedCaller!;
    _trackedCaller = shown;
    _stopRinging();
    if (!_readSettings().showCaller) {
      return;
    }
    await _answered(caller: shown);
  }

  Future<void> onCallEnded() async {
    _removal?.cancel();
    _removal = null;
    _earlyNotificationCaller = null;
    if (_trackedCaller == null) {
      return;
    }
    _trackedCaller = null;
    _outgoing = false;
    _stopRinging();
    final shown = _shownCaller != null;
    _shownCaller = null;
    if (!shown) {
      return;
    }
    await _drop(state: VehicleCallState.ended);
    _idle?.cancel();
    _idle = Timer(StatusFrames.interval * 2, () {
      _idle = null;
      if (_calls.state == VehicleCallState.ended) {
        _calls.update(state: VehicleCallState.idle);
      }
    });
  }

  Future<void> onButton({required CallButton button}) async {
    if (button == CallButton.voiceAssistant) {
      return;
    }
    final settings = _readSettings();
    if (!settings.callButtons || _shownCaller == null) {
      return;
    }
    switch (button) {
      case CallButton.accept:
        if (_calls.state != VehicleCallState.ringing) {
          return;
        }
        if (_outgoing) {
          await _leaveOutgoingCallScreen();
          return;
        }
        final result = await _repository.acceptCall();
        if (result.isRight()) {
          await onCallActive(caller: null);
        } else {
          _logFailure(action: 'Accept call', result: result);
        }
      case CallButton.reject || CallButton.rejectWithSms:
        final sendSms =
            button == CallButton.rejectWithSms &&
            settings.rejectSms &&
            !_outgoing;
        if (sendSms && _rejectingWithSms) {
          return;
        }
        if (sendSms) {
          _rejectingWithSms = true;
        }
        final generation = _generation;
        try {
          final result = await _repository.endCall();
          if (result.isLeft()) {
            _logFailure(action: 'End call', result: result);
            return;
          }
          await onCallEnded();
          if (sendSms && generation == _generation) {
            await _textLastCaller(
              message: settings.rejectMessage,
              generation: generation,
            );
          }
        } finally {
          if (sendSms && generation == _generation) {
            _rejectingWithSms = false;
          }
        }
      case CallButton.voiceAssistant:
        break;
    }
  }

  Future<void> _textLastCaller({
    required String message,
    required int generation,
  }) async {
    for (var attempt = 0; attempt < smsAttempts; attempt++) {
      if (generation != _generation) {
        return;
      }
      if (attempt > 0) {
        await Future<void>.delayed(_smsRetry);
      }
      if (generation != _generation) {
        return;
      }
      final lookup = await _repository.lastCallNumber(within: lastCallerWindow);
      if (generation != _generation) {
        return;
      }
      if (lookup.isLeft()) {
        _logFailure(action: 'Call log lookup', result: lookup);
        return;
      }
      final number = lookup.getRight().toNullable();
      if (number != null) {
        final sent = await _repository.sendSms(number: number, text: message);
        if (sent.isLeft()) {
          _logFailure(action: 'Reject SMS', result: sent);
        }
        return;
      }
    }
    AppLogger.warning('Reject SMS skipped: no recent caller in the call log');
  }

  void _onTelemetry(VehicleTelemetry telemetry) {
    final next = telemetry.switchStatus;
    final previous = _switch;
    _switch = next;
    final button = CallButton.fromSwitch(switchStatus: next);
    if (button == null ||
        button == CallButton.fromSwitch(switchStatus: previous)) {
      return;
    }
    unawaited(onButton(button: button));
  }

  void _show({
    required String caller,
    required Duration every,
    Duration? limit,
  }) {
    _stopRinging();
    _frame = CallFrames.caller(nameOrNumber: caller);
    _push();
    _repeat = Timer.periodic(every, (_) => _push());
    if (limit != null) {
      _timeout = Timer(limit, () => unawaited(onCallEnded()));
    }
  }

  Future<void> _answered({required String caller}) async {
    _shownCaller = caller;
    final status = _drop(state: VehicleCallState.accepted);
    _show(caller: caller, every: CallFrames.activeRepeat);
    await status;
  }

  void _cancelLimit() {
    _timeout?.cancel();
    _timeout = null;
  }

  void _upgradeLabel({required String label}) {
    if (CallFrames.rank(label: label) <=
        CallFrames.rank(label: _trackedCaller)) {
      return;
    }
    _trackedCaller = label;
    if (_shownCaller == null) {
      return;
    }
    _shownCaller = label;
    if (_repeat != null) {
      _frame = CallFrames.caller(nameOrNumber: label);
      _push();
    }
  }

  Future<void> _leaveOutgoingCallScreen() async {
    _stopRinging();
    if (_shownCaller == null || _calls.state != VehicleCallState.ringing) {
      return;
    }
    final status = _drop(state: VehicleCallState.accepted);
    _calls.dismiss();
    await status;
  }

  void _push() {
    final frame = _frame;
    if (frame == null ||
        _pushing ||
        _namedByPhone ||
        !_link.currentStatus.isConnected) {
      return;
    }
    _pushing = true;
    final generation = _generation;
    unawaited(
      _link
          .send(frame: frame)
          .timeout(const Duration(seconds: 5))
          .catchError(
            (Object error, StackTrace stack) => AppLogger.warning(
              'Caller frame not sent',
              error: error,
              stackTrace: stack,
            ),
          )
          .whenComplete(() {
            if (generation == _generation) {
              _pushing = false;
            }
          }),
    );
  }

  Future<void> _drop({required VehicleCallState state}) async {
    if (!_link.currentStatus.isConnected) {
      _calls.update(state: state);
      return;
    }
    final times = _link.currentModel.family == VehicleFamily.smartXonnect
        ? 3
        : 1;
    final sending = _link.sendStatus(times: times, gap: CallFrames.dropGap);
    _calls.update(state: state);
    try {
      await sending;
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Call drop status not sent',
        error: error,
        stackTrace: stack,
      );
    }
  }

  void _stopRinging() {
    _repeat?.cancel();
    _repeat = null;
    _timeout?.cancel();
    _timeout = null;
  }

  void _logFailure({required String action, required Object result}) =>
      AppLogger.warning('$action failed: $result');

  VehicleDisplaySettings _readSettings() {
    try {
      return _settings.read();
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Display settings unreadable',
        error: error,
        stackTrace: stack,
      );
      return const VehicleDisplaySettings();
    }
  }
}
