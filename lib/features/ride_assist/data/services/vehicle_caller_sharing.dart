import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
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
  }) : _link = link,
       _remote = remote,
       _prefs = prefs;

  static const String enabledKey = 'rideAssist.callerSharing';

  final IVehicleLink _link;
  final ICallerSharingDataSource _remote;
  final IPreferencesStore _prefs;
  final _changes = StreamController<CallerSharingStatus>.broadcast();

  CallerSharingStatus _status = CallerSharingStatus.off;
  List<StreamSubscription<Object?>>? _subscriptions;
  String? _address;
  bool _authorized = false;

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
      _link.status.listen((status) => _sync(link: status)),
      _remote.authorized().listen((authorized) {
        _authorized = authorized && _address != null;
        _publish();
      }),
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
      unawaited(_share(address: address));
    }
    _publish();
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
    _changes.add(next);
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    for (final subscription
        in _subscriptions ?? const <StreamSubscription<Object?>>[]) {
      await subscription.cancel();
    }
    _subscriptions = null;
    await _changes.close();
  }
}
