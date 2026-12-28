import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/generic/data/async_lock.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/ride_activity_store.dart';
import '../../domain/entities/drive_backup_status.dart';
import '../../domain/enums/drive_backup_trigger.dart';
import '../../domain/repositories/drive_backup_repository.dart';
import '../data_sources/local/drive_backup_preferences.dart';
import '../data_sources/local/drive_backup_snapshot.dart';
import '../data_sources/remote/drive_auth_data_source.dart';
import '../data_sources/remote/drive_files_data_source.dart';
import '../helpers/drive_backup_codec.dart';
import '../helpers/drive_failure_mapper.dart';
import '../models/drive_backup_file_model.dart';

@LazySingleton(as: IDriveBackupRepository)
class DriveBackupRepositoryImpl implements IDriveBackupRepository {
  DriveBackupRepositoryImpl({
    required DriveBackupSnapshot snapshot,
    required IDriveAuthDataSource auth,
    required DriveFilesDataSource files,
    required DriveBackupPreferences preferences,
    required IRideActivityStore activity,
    required IGarageStore garage,
    @ignoreParam DateTime Function() clock = DateTime.now,
  }) : _snapshot = snapshot,
       _auth = auth,
       _files = files,
       _preferences = preferences,
       _activity = activity,
       _garage = garage,
       _clock = clock;

  static const int keep = 5;
  static const String _name = 'DriveBackup';

  final DriveBackupSnapshot _snapshot;
  final IDriveAuthDataSource _auth;
  final DriveFilesDataSource _files;
  final DriveBackupPreferences _preferences;
  final IRideActivityStore _activity;
  final IGarageStore _garage;
  final DateTime Function() _clock;
  final _lock = AsyncLock();
  late final BehaviorSubject<DriveBackupStatus> _status =
      BehaviorSubject.seeded(_read());

  @override
  DriveBackupStatus get status => _status.value;

  @override
  Stream<DriveBackupStatus> watchStatus() => _status.stream;

  @override
  ResultFuture<DriveBackupStatus> restoreConnection() => _run(() async {
    if (_auth.isConfigured && _preferences.email != null) {
      final email = await _auth.restore();
      if (email != null) {
        await _preferences.saveEmail(email: email);
      }
    }
    return _publish();
  });

  @override
  ResultFuture<void> connect() => _run(() async {
    final email = await _auth.connect();
    if (email != _preferences.email) {
      await _preferences.clear();
    }
    await _preferences.saveEmail(email: email);
    _publish();
    try {
      final latest = await _authorized(
        interactive: true,
        action: (token) => _list(token: token),
      );
      await _preferences.saveLastBackup(
        at: latest.isEmpty ? null : latest.first.createdTime,
      );
      _publish();
    } on AppException catch (error, stackTrace) {
      AppLogger.warning(
        'Latest Drive backup time is unknown',
        error: error,
        stackTrace: stackTrace,
        name: _name,
      );
    }
  });

  @override
  ResultFuture<void> disconnect() => _run(() async {
    await _preferences.clear();
    _publish();
    await _auth.signOut();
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
  ResultFuture<DateTime> backup({required DriveBackupTrigger trigger}) async {
    final result = await _run(() => _backup(trigger: trigger));
    if (trigger == DriveBackupTrigger.automatic) {
      await result.match(
        (failure) => _lock.synchronized(() async {
          if (failure.type == FailureType.cache ||
              !status.connected ||
              !status.autoBackup) {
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
  ResultFuture<void> restore() => _run(() async {
    _ensureIdle();
    _ensureConnected();
    final (file, contents) = await _authorized(
      interactive: true,
      action: (token) async {
        final files = await _list(token: token);
        if (files.isEmpty) {
          throw const NotFoundException(debugMessage: 'no backup');
        }
        final latest = files.first;
        final size = latest.bytes;
        if (size != null && size > DriveBackupCodec.maxBytes) {
          throw const ValidationException(
            statusCode: DriveFailureMapper.tooLarge,
          );
        }
        final bytes = await _files.download(token: token, id: latest.id);
        return (latest, DriveBackupCodec.decode(bytes: bytes));
      },
    );
    _ensureIdle();
    await _snapshot.replace(contents: contents);
    await _garage.load();
    await _preferences.saveFingerprint(
      fingerprint: await DriveBackupCodec.fingerprint(contents: contents),
    );
    await _preferences.saveLastBackup(at: file.createdTime);
    _publish();
  });

  Future<DateTime> _backup({required DriveBackupTrigger trigger}) async {
    _ensureConnected();
    if (!trigger.interactive && !status.autoBackup) {
      return status.lastBackupAt ?? _clock();
    }
    final contents = await _snapshot.export();
    final fingerprint = await DriveBackupCodec.fingerprint(contents: contents);
    final lastBackupAt = status.lastBackupAt;
    if (!trigger.interactive &&
        lastBackupAt != null &&
        fingerprint == _preferences.fingerprint) {
      await _preferences.clearAutoFailure();
      _publish();
      return lastBackupAt;
    }
    final bytes = DriveBackupCodec.encode(contents: contents);
    if (bytes.length > DriveBackupCodec.maxBytes) {
      throw const ValidationException(statusCode: DriveFailureMapper.tooLarge);
    }
    await _authorized(
      interactive: trigger.interactive,
      action: (token) async {
        await _files.upload(
          token: token,
          name: DriveBackupCodec.fileName,
          contentType: DriveBackupCodec.contentType,
          bytes: bytes,
        );
        await _prune(token: token);
      },
    );
    final at = _clock();
    await _preferences.saveLastBackup(at: at);
    await _preferences.saveFingerprint(fingerprint: fingerprint);
    await _preferences.clearAutoFailure();
    _publish();
    return at;
  }

  Future<List<DriveBackupFileModel>> _list({required String token}) async {
    final files = await _files.list(
      token: token,
      names: DriveBackupCodec.fileNames,
    );
    return files.toList()..sort(
      (a, b) => (b.createdTime ?? DateTime(0)).compareTo(
        a.createdTime ?? DateTime(0),
      ),
    );
  }

  Future<void> _prune({required String token}) async {
    try {
      final files = await _list(token: token);
      for (final file in files.skip(keep)) {
        await _files.delete(token: token, id: file.id);
      }
    } on AppException catch (error, stackTrace) {
      AppLogger.warning(
        'Old Drive backups were not removed',
        error: error,
        stackTrace: stackTrace,
        name: _name,
      );
    }
  }

  Future<T> _authorized<T>({
    required bool interactive,
    required Future<T> Function(String token) action,
  }) async {
    final token = await _token(interactive: interactive);
    await _syncEmail();
    try {
      return await action(token);
    } on UnauthorizedException {
      await _auth.clearToken(token: token);
      final fresh = await _token(interactive: interactive);
      return action(fresh);
    }
  }

  Future<String> _token({required bool interactive}) {
    final account = _preferences.email;
    if (account == null) {
      throw const UnauthorizedException(debugMessage: 'not connected');
    }
    return _auth.accessToken(interactive: interactive, account: account);
  }

  Future<void> _syncEmail() async {
    final email = _auth.email;
    if (email != null && email != _preferences.email) {
      await _preferences.clearHistory();
      await _preferences.saveEmail(email: email);
      _publish();
    }
  }

  void _ensureConnected() {
    if (!_auth.isConfigured) {
      throw const PermissionException(debugMessage: 'unconfigured');
    }
    if (_preferences.email == null) {
      throw const UnauthorizedException(debugMessage: 'not connected');
    }
  }

  void _ensureIdle() {
    if (_activity.current.recording) {
      throw const ValidationException(statusCode: DriveFailureMapper.recording);
    }
  }

  DriveBackupStatus _read() => _preferences.read(available: _auth.isConfigured);

  @override
  @disposeMethod
  Future<void> dispose() => _status.close();

  DriveBackupStatus _publish() {
    final next = _read();
    if (!_status.isClosed && next != _status.value) {
      _status.add(next);
    }
    return next;
  }

  ResultFuture<T> _run<T>(Future<T> Function() action) =>
      _guard(() => _lock.synchronized(action));

  ResultFuture<T> _guard<T>(Future<T> Function() action) async => (await guard(
    action,
  )).mapLeft((failure) => DriveFailureMapper.map(failure: failure));
}
