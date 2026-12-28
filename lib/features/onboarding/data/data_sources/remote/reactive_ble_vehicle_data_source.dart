import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/services/vehicle/data/connected_devices_source.dart';
import '../../../../../core/services/vehicle/data/helpers/ble_status_failure.dart';
import '../../../../../core/services/vehicle/data/helpers/smart_xonnect_protocol.dart';
import '../../../domain/entities/vehicle.dart';
import '../../models/vehicle_model.dart';
import 'vehicle_remote_data_source.dart';

@LazySingleton(as: IVehicleRemoteDataSource)
class ReactiveBleVehicleDataSource implements IVehicleRemoteDataSource {
  ReactiveBleVehicleDataSource({
    required FlutterReactiveBle ble,
    required ConnectedDevicesSource connectedDevices,
    @ignoreParam Duration scanTimeout = defaultScanTimeout,
    @ignoreParam Duration settleDuration = defaultSettleDuration,
    @ignoreParam Duration setupTimeout = defaultSetupTimeout,
  }) : _ble = ble,
       _connectedDevices = connectedDevices,
       _scanTimeout = scanTimeout,
       _settleDuration = settleDuration,
       _setupTimeout = setupTimeout;

  static const Duration defaultScanTimeout = Duration(seconds: 15);
  static const Duration defaultSettleDuration = Duration(milliseconds: 1500);
  static const Duration defaultSetupTimeout = Duration(seconds: 15);
  static const Duration statusTimeout = Duration(seconds: 5);

  final FlutterReactiveBle _ble;
  final ConnectedDevicesSource _connectedDevices;
  final Duration _scanTimeout;
  final Duration _settleDuration;
  final Duration _setupTimeout;

  StreamSubscription<DiscoveredDevice>? _scan;
  StreamSubscription<ConnectionStateUpdate>? _connection;
  Completer<void>? _pendingConnect;
  int _connectGeneration = 0;

  @override
  Future<VehicleModel> scan() async {
    await _ensureReady();
    final linked = await _connectedDevices.connectedClusters();
    if (linked.isNotEmpty) {
      final vehicle = linked.first;
      return VehicleModel(
        id: vehicle.address,
        name: vehicle.name,
        rssi: Vehicle.measuredPowerAtOneMetre,
      );
    }
    await _scan?.cancel();
    final found = <String, DiscoveredDevice>{};
    final firstHit = Completer<void>();
    final subscription = _ble
        .scanForDevices(withServices: const [], scanMode: ScanMode.lowLatency)
        .listen(
          (device) {
            if (!SmartXonnectProtocol.isClusterName(name: device.name)) {
              return;
            }
            found[device.id] = device;
            if (!firstHit.isCompleted) {
              firstHit.complete();
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!firstHit.isCompleted) {
              firstHit.completeError(error, stackTrace);
            }
          },
        );
    _scan = subscription;
    try {
      await firstHit.future.timeout(_scanTimeout);
      await Future<void>.delayed(_settleDuration);
    } on TimeoutException catch (error) {
      throw BluetoothException(
        reason: BluetoothFailureReason.deviceNotFound,
        cause: error,
      );
    } on AppException {
      rethrow;
    } on Exception catch (error) {
      throw BluetoothException(
        reason:
            _ble.status.failureReason ?? BluetoothFailureReason.deviceNotFound,
        cause: error,
      );
    } finally {
      await subscription.cancel();
      if (identical(_scan, subscription)) {
        _scan = null;
      }
    }
    final nearest = found.values.reduce((a, b) => a.rssi >= b.rssi ? a : b);
    return VehicleModel(id: nearest.id, name: nearest.name, rssi: nearest.rssi);
  }

  @override
  Future<void> connect({required String vehicleId}) async {
    final generation = ++_connectGeneration;
    _completePendingConnect();
    await _ensureReady();
    if (generation != _connectGeneration) {
      throw _superseded();
    }
    final previous = _connection;
    _connection = null;
    await previous?.cancel();
    if (generation != _connectGeneration) {
      throw _superseded();
    }
    final connected = _pendingConnect = Completer<void>();
    final subscription = _ble
        .connectToDevice(id: vehicleId, connectionTimeout: _setupTimeout)
        .listen(
          (update) {
            final failed =
                update.connectionState == DeviceConnectionState.disconnected;
            if (connected.isCompleted) {
              return;
            }
            if (update.connectionState == DeviceConnectionState.connected) {
              connected.complete();
            } else if (failed) {
              connected.completeError(
                BluetoothException(
                  reason: BluetoothFailureReason.connectionFailed,
                  debugMessage: update.failure?.message,
                ),
              );
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!connected.isCompleted) {
              connected.completeError(error, stackTrace);
            }
          },
        );
    _connection = subscription;
    try {
      await connected.future.timeout(_setupTimeout);
      if (generation != _connectGeneration) {
        await _cancelSubscription(subscription);
        throw _superseded();
      }
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _ble.requestMtu(
          deviceId: vehicleId,
          mtu: SmartXonnectProtocol.mtu,
        );
        if (generation != _connectGeneration) {
          await _cancelSubscription(subscription);
          throw _superseded();
        }
      }
      await _ble.discoverAllServices(vehicleId);
      if (generation != _connectGeneration) {
        await _cancelSubscription(subscription);
        throw _superseded();
      }
      final service = SmartXonnectProtocol.clusterService(
        services: await _ble.getDiscoveredServices(vehicleId),
      );
      if (generation != _connectGeneration) {
        await _cancelSubscription(subscription);
        throw _superseded();
      }
      final writable = SmartXonnectProtocol.isWritable(service: service);
      if (!writable) {
        throw const BluetoothException(
          reason: BluetoothFailureReason.incompatible,
        );
      }
    } on AppException {
      await _cancelSubscription(subscription);
      rethrow;
    } on Exception catch (error) {
      await _cancelSubscription(subscription);
      if (generation != _connectGeneration) {
        throw _superseded();
      }
      throw BluetoothException(
        reason: BluetoothFailureReason.connectionFailed,
        cause: error,
      );
    } finally {
      if (identical(_pendingConnect, connected)) {
        _pendingConnect = null;
      }
    }
  }

  @override
  Future<void> disconnect() async {
    _connectGeneration++;
    _completePendingConnect();
    final previous = _connection;
    _connection = null;
    await previous?.cancel();
  }

  void _completePendingConnect() {
    final pending = _pendingConnect;
    _pendingConnect = null;
    if (pending != null && !pending.isCompleted) {
      pending.completeError(_superseded());
    }
  }

  BluetoothException _superseded() => const BluetoothException(
    reason: BluetoothFailureReason.connectionFailed,
    debugMessage: 'superseded',
  );

  Future<void> _cancelSubscription(
    StreamSubscription<ConnectionStateUpdate> subscription,
  ) async {
    if (identical(_connection, subscription)) {
      _connection = null;
    }
    await subscription.cancel();
  }

  Future<void> _ensureReady() async {
    final status = await _ble.statusStream
        .firstWhere((status) => status != BleStatus.unknown)
        .timeout(statusTimeout, onTimeout: () => BleStatus.unknown);
    final reason = status.failureReason;
    if (reason != null) {
      throw BluetoothException(reason: reason);
    }
  }
}
