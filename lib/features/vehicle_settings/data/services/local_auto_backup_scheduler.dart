import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/services/vehicle/domain/entities/ride_activity.dart';
import '../../../../core/services/vehicle/domain/ride_activity_store.dart';
import '../../domain/entities/local_backup_status.dart';
import '../../domain/enums/local_backup_trigger.dart';
import '../../domain/repositories/local_backup_repository.dart';
import '../../domain/services/local_auto_backup.dart';
import '../data_sources/local/local_backup_changes_data_source.dart';

@LazySingleton(as: ILocalAutoBackup)
class LocalAutoBackupScheduler implements ILocalAutoBackup {
  LocalAutoBackupScheduler({
    required ILocalBackupRepository repository,
    required LocalBackupChangesDataSource changes,
    required IRideActivityStore activity,
    @ignoreParam Duration debounce = defaultDebounce,
  }) : _repository = repository,
       _changes = changes,
       _activity = activity,
       _debounce = debounce;

  static const Duration defaultDebounce = Duration(seconds: 30);

  final ILocalBackupRepository _repository;
  final LocalBackupChangesDataSource _changes;
  final IRideActivityStore _activity;
  final Duration _debounce;

  StreamSubscription<void>? _tableChanges;
  StreamSubscription<RideActivity>? _rides;
  StreamSubscription<LocalBackupStatus>? _statuses;
  Timer? _timer;
  bool _pending = false;
  bool _running = false;
  bool _wasAutoEnabled = false;

  @override
  void start() {
    if (_tableChanges != null) {
      return;
    }
    _wasAutoEnabled = _repository.status.autoBackup;
    _tableChanges = _changes.watch().listen((_) => _schedule());
    _rides = _activity.changes.listen((activity) {
      if (activity.recording) {
        _timer?.cancel();
      } else if (_pending) {
        _schedule();
      }
    });
    _statuses = _repository.watchStatus().listen((status) {
      final enabledNow = status.autoBackup;
      if (!enabledNow) {
        _timer?.cancel();
        _timer = null;
        _pending = false;
      } else if (!_wasAutoEnabled) {
        _schedule();
      }
      _wasAutoEnabled = enabledNow;
    });
    final current = _repository.status;
    if (current.autoBackup &&
        (current.autoBackupFailed || !current.hasBackup)) {
      _schedule();
    }
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _pending = false;
    await _tableChanges?.cancel();
    await _rides?.cancel();
    await _statuses?.cancel();
    _tableChanges = null;
    _rides = null;
    _statuses = null;
  }

  void _schedule() {
    if (_tableChanges == null || !_repository.status.autoBackup) {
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
    if (_tableChanges == null || _running || _activity.current.recording) {
      return;
    }
    _pending = false;
    _running = true;
    try {
      await _repository.backup(trigger: LocalBackupTrigger.automatic);
    } finally {
      _running = false;
    }
    if (_pending && _tableChanges != null) {
      _schedule();
    }
  }
}
