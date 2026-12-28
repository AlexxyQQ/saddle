import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/domain/entities/garage.dart';
import '../../../../core/services/vehicle/domain/entities/paired_vehicle.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/entities/vehicle_search_status.dart';
import '../../domain/enums/vehicle_search_signal.dart';
import '../../domain/repositories/vehicle_search_repository.dart';
import '../../domain/services/vehicle_search_keeper.dart';

@LazySingleton(as: IVehicleSearchKeeper)
class LinkVehicleSearchKeeper implements IVehicleSearchKeeper {
  LinkVehicleSearchKeeper({
    required IVehicleLink link,
    required IGarageStore garage,
    required IVehicleSearchRepository repository,
    @ignoreParam Duration retry = defaultRetry,
  }) : _link = link,
       _garage = garage,
       _repository = repository,
       _retry = retry;

  static const Duration defaultRetry = Duration(seconds: 30);
  static const String logName = 'VehicleSearch';

  final IVehicleLink _link;
  final IGarageStore _garage;
  final IVehicleSearchRepository _repository;
  final Duration _retry;
  final _statuses = StreamController<VehicleSearchStatus>.broadcast();

  VehicleSearchStatus _status = const VehicleSearchStatus();
  bool _ready = false;
  bool _enabled = false;
  PairedVehicle? _vehicle;
  VehicleLinkStatus _linkStatus = VehicleLinkStatus.disconnected;
  bool _suspended = false;
  bool _dialing = false;
  String? _target;
  Timer? _retryTimer;
  List<StreamSubscription<Object?>>? _subscriptions;

  @override
  VehicleSearchStatus get current => _status;

  @override
  Stream<VehicleSearchStatus> watch() => Stream.multi((controller) {
    if (_ready) {
      controller.add(_status);
    }
    final sub = _statuses.stream.listen(
      controller.add,
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.onCancel = sub.cancel;
  });

  @override
  void start() {
    if (_subscriptions != null) {
      return;
    }
    _linkStatus = _link.currentStatus;
    _vehicle = _garage.current.selected?.paired;
    _subscriptions = [
      _repository.watchEnabled().listen(
        _onEnabled,
        onError: (Object error, StackTrace stack) => _warn(
          what: 'Search setting stream failed',
          error: error,
          stack: stack,
        ),
      ),
      _garage.changes.listen(
        _onGarage,
        onError: (Object error, StackTrace stack) =>
            _warn(what: 'Garage stream failed', error: error, stack: stack),
      ),
      _link.status.listen(
        _onLink,
        onError: (Object error, StackTrace stack) => _warn(
          what: 'Link status stream failed',
          error: error,
          stack: stack,
        ),
      ),
      _repository.signals().listen(
        _onSignal,
        onError: (Object error, StackTrace stack) =>
            _warn(what: 'Search signals failed', error: error, stack: stack),
      ),
    ];
    _refresh();
    unawaited(_checkStopRequest());
  }

  @override
  Future<void> stop() async {
    _retryTimer?.cancel();
    _retryTimer = null;
    final subscriptions = _subscriptions ?? const [];
    _subscriptions = null;
    await Future.wait([for (final sub in subscriptions) sub.cancel()]);
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    await stop();
    await _statuses.close();
  }

  void _onEnabled(bool enabled) {
    if (_ready && enabled == _enabled) {
      return;
    }
    _ready = true;
    _enabled = enabled;
    if (enabled) {
      _suspended = false;
    }
    _refresh();
  }

  void _onGarage(Garage garage) {
    final next = garage.selected?.paired;
    if (next?.address != _vehicle?.address) {
      _suspended = false;
      _target = null;
    }
    _vehicle = next;
    _refresh();
  }

  void _onLink(VehicleLinkStatus status) {
    final previous = _linkStatus;
    _linkStatus = status;
    if (status != VehicleLinkStatus.disconnected) {
      _suspended = false;
    } else if (previous != VehicleLinkStatus.disconnected && !_dialing) {
      _suspended = true;
      _target = null;
    }
    _refresh();
  }

  void _onSignal(VehicleSearchSignal signal) {
    switch (signal) {
      case VehicleSearchSignal.nearby:
        if (_enabled && _vehicle != null && !_suspended) {
          unawaited(_link.redialNow());
        }
      case VehicleSearchSignal.stopRequested:
        unawaited(_stopFromNotification());
    }
  }

  Future<void> _checkStopRequest() async {
    final requested = await _repository.takeStopRequest();
    if (requested.getOrElse((_) => false)) {
      await _disable();
    }
  }

  Future<void> _stopFromNotification() async {
    await _repository.takeStopRequest();
    await _disable();
  }

  Future<void> _disable() async {
    _onEnabled(false);
    final saved = await _repository.setEnabled(enabled: false);
    saved.match(
      (failure) => AppLogger.warning(
        'Search setting not saved',
        error: failure,
        name: logName,
      ),
      (_) {},
    );
    await _link.disconnect();
  }

  void _refresh() {
    if (!_ready) {
      return;
    }
    final next = VehicleSearchStatus.resolve(
      enabled: _enabled,
      vehicle: _vehicle,
      link: _linkStatus,
      suspended: _suspended,
    );
    if (next != _status) {
      _status = next;
      if (!_statuses.isClosed) {
        _statuses.add(next);
      }
    }
    _keepLinked();
  }

  void _keepLinked() {
    final vehicle = _vehicle;
    if (_subscriptions == null || !_enabled || vehicle == null || _suspended) {
      _retryTimer?.cancel();
      _retryTimer = null;
      return;
    }
    if (_dialing || _retryTimer != null) {
      return;
    }
    if (_target == vehicle.address &&
        _linkStatus != VehicleLinkStatus.disconnected) {
      return;
    }
    unawaited(_dial(vehicle: vehicle));
  }

  Future<void> _dial({required PairedVehicle vehicle}) async {
    _dialing = true;
    try {
      await _link.connect(vehicle: vehicle);
      _target = vehicle.address;
    } on Object catch (error, stack) {
      _target = null;
      _warn(what: 'Background connect failed', error: error, stack: stack);
      if (_subscriptions != null) {
        _retryTimer = Timer(_retry, () {
          _retryTimer = null;
          if (_subscriptions != null) {
            _keepLinked();
          }
        });
      }
    } finally {
      _dialing = false;
    }
    if (_target != null &&
        _link.currentStatus == VehicleLinkStatus.disconnected) {
      _linkStatus = VehicleLinkStatus.disconnected;
      _suspended = true;
      _target = null;
      _refresh();
    }
  }

  void _warn({
    required String what,
    required Object error,
    required StackTrace stack,
  }) => AppLogger.warning(what, error: error, stackTrace: stack, name: logName);
}
