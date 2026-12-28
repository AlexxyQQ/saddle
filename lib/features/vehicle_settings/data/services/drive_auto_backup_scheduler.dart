import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/services/vehicle/domain/entities/ride_activity.dart';
import '../../../../core/services/vehicle/domain/ride_activity_store.dart';
import '../../domain/enums/drive_backup_trigger.dart';
import '../../domain/repositories/drive_backup_repository.dart';
import '../../domain/services/drive_auto_backup.dart';
import '../data_sources/local/drive_ride_saves_data_source.dart';

@LazySingleton(as: IDriveAutoBackup)
class DriveAutoBackupScheduler implements IDriveAutoBackup {
  DriveAutoBackupScheduler({
    required IDriveBackupRepository repository,
    required DriveRideSavesDataSource rideSaves,
    required IRideActivityStore activity,
    @ignoreParam Duration debounce = defaultDebounce,
  }) : _repository = repository,
       _rideSaves = rideSaves,
       _activity = activity,
       _debounce = debounce;

  static const Duration defaultDebounce = Duration(seconds: 30);

  final IDriveBackupRepository _repository;
  final DriveRideSavesDataSource _rideSaves;
  final IRideActivityStore _activity;
  final Duration _debounce;

  StreamSubscription<void>? _saves;
  StreamSubscription<RideActivity>? _rides;
  Timer? _timer;
  bool _pending = false;
  bool _running = false;

  @override
  void start() {
    if (_saves != null) {
      return;
    }
    _saves = _rideSaves.watch().listen((_) => _schedule());
    _rides = _activity.changes.listen((activity) {
      if (activity.recording) {
        _timer?.cancel();
      } else if (_pending) {
        _schedule();
      }
    });
    if (_repository.status.autoBackupFailed) {
      _schedule();
    }
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _pending = false;
    await _saves?.cancel();
    await _rides?.cancel();
    _saves = null;
    _rides = null;
  }

  void _schedule() {
    if (_saves == null) {
      return;
    }
    final status = _repository.status;
    if (!status.connected || !status.autoBackup) {
      return;
    }
    _pending = true;
    _timer?.cancel();
    if (_activity.current.recording) {
      return;
    }
    _timer = Timer(_debounce, () => unawaited(_run()));
  }

  Future<void> _run() async {
    _timer = null;
    if (_saves == null || _running || _activity.current.recording) {
      return;
    }
    _pending = false;
    _running = true;
    try {
      await _repository.backup(trigger: DriveBackupTrigger.automatic);
    } finally {
      _running = false;
    }
    if (_pending && _saves != null) {
      _schedule();
    }
  }
}
