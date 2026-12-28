import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/data/helpers/cluster_control_frames.dart';
import '../../../../core/services/vehicle/domain/call_activity.dart';
import '../../../../core/services/vehicle/domain/cluster_settings_store.dart';
import '../../../../core/services/vehicle/domain/enums/ancs_command.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_call_state.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../../../core/storage/key_value_stores.dart';
import '../../domain/enums/caller_sharing_status.dart';
import '../../domain/services/caller_sharing.dart';
import '../data_sources/remote/caller_sharing_data_source.dart';

@LazySingleton(as: ICallerSharing)
class VehicleCallerSharing implements ICallerSharing {
  VehicleCallerSharing({
    required IVehicleLink link,
    required ICallerSharingDataSource remote,
    required IPreferencesStore prefs,
    required ICallActivity calls,
    required IClusterSettingsStore clusterSettings,
  }) : _link = link,
       _remote = remote,
       _prefs = prefs,
       _calls = calls,
       _clusterSettings = clusterSettings;

  static const String enabledKey = 'rideAssist.callerSharing';
  static const Duration maxCallPause = Duration(seconds: 65);
  static const Set<VehicleModel> pauseModels = {
    VehicleModel.ntorqSmartXonnect,
    VehicleModel.ntorqU577Base,
    VehicleModel.ntorqU577Premium,
    VehicleModel.ntorqU716,
    VehicleModel.raider,
    VehicleModel.jupiterU408,
    VehicleModel.apacheRr310,
    VehicleModel.apacheRtr310,
    VehicleModel.apacheN597,
    VehicleModel.ntorqU812,
    VehicleModel.zestU714,
  };

  final IVehicleLink _link;
  final ICallerSharingDataSource _remote;
  final IPreferencesStore _prefs;
  final ICallActivity _calls;
  final IClusterSettingsStore _clusterSettings;
  final _changes = StreamController<CallerSharingStatus>.broadcast();

  CallerSharingStatus _status = CallerSharingStatus.off;
  List<StreamSubscription<Object?>>? _subscriptions;
  String? _address;
  bool _authorized = false;
  bool _ancsSent = false;
  int _ancsGeneration = 0;
  int? _sendingAncsGeneration;
  bool _pausedCycle = false;

  @override
  CallerSharingStatus get current => _status;

  @override
  Stream<CallerSharingStatus> watch() => Stream.multi((controller) {
    controller.add(_status);
    final changes = _changes.stream.listen(
      controller.add,
      onDone: controller.close,
    );
    controller.onCancel = changes.cancel;
  });

  @override
  void start() {
    if (_subscriptions != null || !_remote.supported) {
      return;
    }
    _subscriptions = [
      _link.status.listen(
        (status) => _sync(link: status),
        onError: (Object error, StackTrace stack) => AppLogger.warning(
          'Caller sharing link status failed',
          error: error,
          stackTrace: stack,
        ),
      ),
      _link.models.listen(
        (_) => _onStateChanged(),
        onError: (Object error, StackTrace stack) => AppLogger.warning(
          'Caller sharing model stream failed',
          error: error,
          stackTrace: stack,
        ),
      ),
      _remote.authorized().listen(
        (authorized) {
          _authorized = authorized && _address != null;
          _publish();
          _onStateChanged();
        },
        onError: (Object error, StackTrace stack) => AppLogger.warning(
          'Caller sharing authorization stream failed',
          error: error,
          stackTrace: stack,
        ),
      ),
      _calls.changes.listen(
        (_) => _syncPause(),
        onError: (Object error, StackTrace stack) => AppLogger.warning(
          'Caller sharing call state failed',
          error: error,
          stackTrace: stack,
        ),
      ),
    ];
    _sync(link: _link.currentStatus);
  }

  @override
  ResultFuture<void> setEnabled({required bool enabled}) => guard(() async {
    await _prefs.setBool(key: enabledKey, value: enabled);
    if (_remote.supported) {
      _sync(link: _link.currentStatus);
    }
  });

  bool get _enabled => _prefs.getBool(key: enabledKey) ?? false;

  void _sync({required VehicleLinkStatus link}) {
    final address = _enabled && link.isConnected ? _link.currentAddress : null;
    if (address != _address) {
      _address = address;
      _authorized = false;
      _ancsSent = false;
      _ancsGeneration++;
      _sendingAncsGeneration = null;
      unawaited(_share(address: address));
    }
    if (!link.isConnected) {
      _ancsSent = false;
      _ancsGeneration++;
      _sendingAncsGeneration = null;
    }
    _publish();
    _onStateChanged();
  }

  void _onStateChanged() {
    _maybeSendAncs();
    _syncPause();
  }

  void _maybeSendAncs() {
    if (!_status.isActive ||
        _ancsSent ||
        _sendingAncsGeneration == _ancsGeneration ||
        !_link.currentStatus.isConnected ||
        !_link.currentModel.capabilities.ancsControl) {
      return;
    }
    final frame = ClusterControlFrames.ancs(
      model: _link.currentModel,
      level:
          _clusterSettings.brightnessLevel ?? ClusterControlFrames.defaultLevel,
      command: AncsCommand.normal,
    );
    if (frame == null) {
      return;
    }
    unawaited(_sendAncs(frame: frame, generation: _ancsGeneration));
  }

  Future<void> _sendAncs({
    required List<int> frame,
    required int generation,
  }) async {
    _sendingAncsGeneration = generation;
    try {
      await _link.send(frame: frame);
      if (generation == _ancsGeneration && _link.currentStatus.isConnected) {
        _ancsSent = true;
      }
    } on Object catch (error, stack) {
      AppLogger.warning(
        'ANCS control frame not sent',
        error: error,
        stackTrace: stack,
      );
    } finally {
      if (_sendingAncsGeneration == generation) {
        _sendingAncsGeneration = null;
      }
    }
  }

  void _syncPause() {
    final shouldPause =
        _status.isActive &&
        _link.currentStatus.isConnected &&
        _calls.state == VehicleCallState.ringing &&
        pauseModels.contains(_link.currentModel);
    if (shouldPause && !_pausedCycle) {
      _pausedCycle = true;
      _link.pauseCycle(maxPause: maxCallPause);
    } else if (!shouldPause && _pausedCycle) {
      _pausedCycle = false;
      _link.resumeCycle();
    }
  }

  Future<void> _share({required String? address}) async {
    try {
      await _remote.share(address: address);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Notification sharing request failed',
        error: error,
        stackTrace: stack,
      );
    }
  }

  void _publish() {
    final next = !_enabled
        ? CallerSharingStatus.off
        : _address == null
        ? CallerSharingStatus.waiting
        : _authorized
        ? CallerSharingStatus.active
        : CallerSharingStatus.needsAccess;
    if (next == _status) {
      return;
    }
    _status = next;
    if (!_changes.isClosed) {
      _changes.add(next);
    }
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    if (_pausedCycle) {
      _pausedCycle = false;
      _link.resumeCycle();
    }
    for (final subscription
        in _subscriptions ?? const <StreamSubscription<Object?>>[]) {
      await subscription.cancel();
    }
    _subscriptions = null;
    await _changes.close();
  }
}
