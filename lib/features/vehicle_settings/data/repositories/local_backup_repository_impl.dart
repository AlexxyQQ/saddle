import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/generic/data/async_lock.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/ride_activity_store.dart';
import '../../domain/entities/local_backup_status.dart';
import '../../domain/enums/local_backup_trigger.dart';
import '../../domain/repositories/local_backup_repository.dart';
import '../data_sources/local/local_backup_preferences.dart';
import '../data_sources/local/local_backup_snapshot.dart';
import '../data_sources/local/local_backup_storage_data_source.dart';
import '../helpers/drive_backup_codec.dart';
import '../helpers/drive_failure_mapper.dart';
import '../helpers/local_backup_failure_mapper.dart';
import '../models/local_backup_file_model.dart';

@LazySingleton(as: ILocalBackupRepository)
class LocalBackupRepositoryImpl implements ILocalBackupRepository {
  LocalBackupRepositoryImpl({
    required LocalBackupSnapshot snapshot,
    required ILocalBackupStorageDataSource storage,
    required LocalBackupPreferences preferences,
    required IRideActivityStore activity,
    required IGarageStore garage,
    @ignoreParam DateTime Function() clock = DateTime.now,
  }) : _snapshot = snapshot,
       _storage = storage,
       _preferences = preferences,
       _activity = activity,
       _garage = garage,
       _clock = clock;

  static const int keep = 5;

  final LocalBackupSnapshot _snapshot;
  final ILocalBackupStorageDataSource _storage;
  final LocalBackupPreferences _preferences;
  final IRideActivityStore _activity;
  final IGarageStore _garage;
  final DateTime Function() _clock;
  final _lock = AsyncLock();
  late final BehaviorSubject<LocalBackupStatus> _status =
      BehaviorSubject.seeded(_preferences.read());

  @override
  LocalBackupStatus get status => _status.value;

  @override
  Stream<LocalBackupStatus> watchStatus() => _status.stream;

  @override
  ResultFuture<LocalBackupStatus> refresh() => _run(() async {
    final files = await _storage.list();
    await _preferences.saveStorageSummary(
      count: files.length,
      latestFileName: files.isEmpty ? null : files.first.fileName,
    );
    await _preferences.saveLastBackup(
      at: files.isEmpty ? null : files.first.createdAt,
    );
    return _publish();
  });

  @override
  ResultFuture<void> setAutoBackup({required bool enabled}) => _guard(() async {
    await _preferences.saveAutoBackup(enabled: enabled);
    if (!enabled) {
      await _preferences.clearAutoFailure();
    }
    _publish();
  });

  @override
  ResultFuture<DateTime> backup({required LocalBackupTrigger trigger}) async {
    final result = await _run(() async {
      final saved = await _saveBackup(trigger: trigger);
      return saved.createdAt;
    });
    if (trigger == LocalBackupTrigger.automatic) {
      await result.match(
        (failure) => _lock.synchronized(() async {
          if (failure.type == FailureType.cache || !status.autoBackup) {
            return;
          }
          await _preferences.saveAutoFailure(
            at: _clock(),
            messageKey: failure.messageKey,
          );
          _publish();
        }),
        (_) async {},
      );
    }
    return result;
  }

  @override
  ResultFuture<DateTime> exportFile() => _run(() async {
    final saved = await _saveBackup(trigger: LocalBackupTrigger.export);
    await _storage.exportFile(path: saved.path);
    return saved.createdAt;
  });

  @override
  ResultFuture<void> restore() => _run(() async {
    _ensureIdle();
    final latest = await _storage.latest();
    if (latest == null) {
      throw const NotFoundException(debugMessage: 'no local backup');
    }
    if (latest.bytes > DriveBackupCodec.maxBytes) {
      throw const ValidationException(statusCode: DriveFailureMapper.tooLarge);
    }
    final bytes = await _storage.read(path: latest.path);
    final contents = DriveBackupCodec.decode(bytes: bytes);
    _ensureIdle();
    await _snapshot.replace(contents: contents);
    await _garage.load();
    await _preferences.saveFingerprint(
      fingerprint: await DriveBackupCodec.fingerprint(contents: contents),
    );
    await _preferences.saveLastBackup(at: latest.createdAt);
    _publish();
  });

  Future<LocalBackupFileModel> _saveBackup({
    required LocalBackupTrigger trigger,
  }) async {
    if (!trigger.interactive && !status.autoBackup) {
      final latest = await _storage.latest();
      if (latest != null) {
        return latest;
      }
      return LocalBackupFileModel(
        path: '',
        fileName: '',
        bytes: 0,
        createdAt: status.lastBackupAt ?? _clock(),
      );
    }
    final contents = await _snapshot.export();
    final fingerprint = await DriveBackupCodec.fingerprint(contents: contents);
    final latest = await _storage.latest();
    if (!trigger.interactive &&
        latest != null &&
        fingerprint == _preferences.fingerprint) {
      await _preferences.clearAutoFailure();
      _publish();
      return latest;
    }
    final bytes = DriveBackupCodec.encode(contents: contents);
    if (bytes.length > DriveBackupCodec.maxBytes) {
      throw const ValidationException(statusCode: DriveFailureMapper.tooLarge);
    }
    final at = _clock();
    final saved = await _storage.save(bytes: bytes, at: at, keep: keep);
    final files = await _storage.list();
    await _preferences.saveLastBackup(at: saved.createdAt);
    await _preferences.saveStorageSummary(
      count: files.length,
      latestFileName: saved.fileName,
    );
    await _preferences.saveFingerprint(fingerprint: fingerprint);
    await _preferences.clearAutoFailure();
    _publish();
    return saved;
  }

  void _ensureIdle() {
    if (_activity.current.recording) {
      throw const ValidationException(statusCode: DriveFailureMapper.recording);
    }
  }

  @override
  @disposeMethod
  Future<void> dispose() => _status.close();

  LocalBackupStatus _publish() {
    final next = _preferences.read();
    if (!_status.isClosed && next != _status.value) {
      _status.add(next);
    }
    return next;
  }

  ResultFuture<T> _run<T>(Future<T> Function() action) =>
      _guard(() => _lock.synchronized(action));

  ResultFuture<T> _guard<T>(Future<T> Function() action) async => (await guard(
    action,
  )).mapLeft((failure) => LocalBackupFailureMapper.map(failure: failure));
}
