import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/data/helpers/sms_sender_frames.dart';
import '../../../../core/services/vehicle/domain/call_activity.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import '../../../../core/services/vehicle/domain/message_counts_store.dart';
import '../../../../core/services/vehicle/domain/navigation_activity.dart';
import '../../../../core/services/vehicle/domain/text_hold.dart';
import '../../../../core/services/vehicle/domain/vehicle_display_settings_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/entities/ride_notice.dart';
import '../../domain/repositories/ride_assist_repository.dart';
import '../../domain/services/message_session.dart';

@LazySingleton(as: IMessageSession)
class VehicleMessageSession implements IMessageSession {
  VehicleMessageSession({
    required IVehicleLink link,
    required ITextHold textHold,
    required IRideAssistRepository repository,
    required IVehicleDisplaySettingsStore settings,
    required IMessageCountsStore counts,
    required ICallActivity calls,
    required INavigationActivity navigation,
  }) : _link = link,
       _textHold = textHold,
       _repository = repository,
       _settings = settings,
       _counts = counts,
       _calls = calls,
       _navigation = navigation;

  static const Duration smsHold = Duration(seconds: 4);

  final IVehicleLink _link;
  final ITextHold _textHold;
  final IRideAssistRepository _repository;
  final IVehicleDisplaySettingsStore _settings;
  final IMessageCountsStore _counts;
  final ICallActivity _calls;
  final INavigationActivity _navigation;

  StreamSubscription<RideNotice>? _notices;
  int _smsSeq = 0;

  @override
  void start() {
    if (_notices != null) {
      return;
    }
    _notices = _repository.notices().listen(
      _onNotice,
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Message notices failed',
        error: error,
        stackTrace: stack,
      ),
    );
  }

  @override
  Future<void> stop() async {
    _smsSeq++;
    final notices = _notices?.cancel();
    _notices = null;
    await notices;
  }

  void _onNotice(RideNotice notice) {
    switch (notice) {
      case RideMessageCountsNotice(:final counts):
        _counts.update(counts: counts);
      case RideSmsReceivedNotice(:final sender):
        unawaited(onSms(sender: sender));
      case RideNavigationNotice() ||
          RideNavigationRemovedNotice() ||
          RideNavigationEndedNotice() ||
          RideIncomingCallNotice() ||
          RideCallActiveNotice() ||
          RideCallEndedNotice() ||
          RidePhoneRingingNotice() ||
          RidePhoneOffhookNotice() ||
          RidePhoneIdleNotice():
        break;
    }
  }

  Future<void> onSms({required String sender}) async {
    if (!_readSettings().messageCounts ||
        !_link.currentStatus.isConnected ||
        _calls.onScreen ||
        _navigation.active ||
        _textHold.held) {
      return;
    }
    final model = _link.currentModel;
    final frame = SmsSenderFrames.encode(model: model, sender: sender);
    if (frame == null) {
      return;
    }
    final seq = ++_smsSeq;
    try {
      await _link.sendHeldText(frame: frame, hold: smsHold);
      final gap = SmsSenderFrames.repeatGap(model: model);
      for (var i = 1; i < SmsSenderFrames.repeatCount; i++) {
        await Future<void>.delayed(gap);
        if (seq != _smsSeq ||
            !_readSettings().messageCounts ||
            !_link.currentStatus.isConnected ||
            _calls.onScreen ||
            _navigation.active) {
          return;
        }
        await _link.send(frame: frame);
      }
    } on Object catch (error, stack) {
      AppLogger.warning(
        'SMS sender frame not sent',
        error: error,
        stackTrace: stack,
      );
    }
  }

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
