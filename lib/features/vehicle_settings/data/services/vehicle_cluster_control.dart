import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/vehicle/data/helpers/cluster_control_frames.dart';
import '../../../../core/services/vehicle/domain/cluster_settings_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/entities/cluster_control_info.dart';
import '../../domain/services/cluster_control.dart';

@LazySingleton(as: IClusterControl)
class VehicleClusterControl implements IClusterControl {
  VehicleClusterControl({
    required IVehicleLink link,
    required IClusterSettingsStore store,
    @ignoreParam DateTime Function() clock = DateTime.now,
  }) : _link = link,
       _store = store,
       _clock = clock;

  final IVehicleLink _link;
  final IClusterSettingsStore _store;
  final DateTime Function() _clock;
  final _changes = StreamController<void>.broadcast(sync: true);

  @override
  ClusterControlInfo get current => ClusterControlInfo(
    model: _link.currentModel,
    connected: _link.currentStatus.isConnected,
    level: _store.brightnessLevel,
    turnSignalCutoff: _store.turnSignalCutoff,
  );

  @override
  Stream<ClusterControlInfo> watch() {
    final subscriptions = <StreamSubscription<Object?>>[];
    late final StreamController<ClusterControlInfo> controller;
    void push(Object? _) => controller.add(current);
    controller = StreamController<ClusterControlInfo>(
      onListen: () {
        push(null);
        subscriptions.addAll([
          _link.status.listen(push),
          _link.models.listen(push),
          _changes.stream.listen(push),
        ]);
      },
      onCancel: () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
        await controller.close();
      },
    );
    return controller.stream.distinct();
  }

  @override
  ResultFuture<bool> findMe() => guard(_link.startFindMe);

  @override
  ResultFuture<void> setBrightness({required int level}) => guard(() async {
    final cutoff = _store.turnSignalCutoff;
    if (cutoff == null) {
      throw const ValidationException(
        debugMessage: 'Turn-signal cut-off not chosen',
      );
    }
    final clamped = level.clamp(
      ClusterControlInfo.minLevel,
      ClusterControlInfo.maxLevel,
    );
    await _write(level: clamped, cutoff: cutoff);
    await _store.setBrightnessLevel(level: clamped);
    _changes.add(null);
  });

  @override
  ResultFuture<void> setTurnSignalCutoff({required bool enabled}) =>
      guard(() async {
        await _write(
          level: _store.brightnessLevel ?? ClusterControlInfo.defaultLevel,
          cutoff: enabled,
        );
        await _store.setTurnSignalCutoff(enabled: enabled);
        _changes.add(null);
      });

  @override
  @disposeMethod
  Future<void> dispose() => _changes.close();

  Future<void> _write({required int level, required bool cutoff}) async {
    if (!_link.currentStatus.isConnected) {
      throw const BluetoothException(
        reason: BluetoothFailureReason.connectionFailed,
      );
    }
    final frame = ClusterControlFrames.brightness(
      model: _link.currentModel,
      level: level,
      autoTurnSignalCutoff: cutoff,
      now: _clock(),
    );
    if (frame == null) {
      throw const ValidationException(debugMessage: 'Brightness unsupported');
    }
    await _link.send(frame: frame);
  }
}
