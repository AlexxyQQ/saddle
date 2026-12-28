import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/generic/data/async_lock.dart';
import '../../domain/entities/crash_alert_settings.dart';
import '../../domain/helpers/contact_number.dart';
import '../../domain/params/add_contact_params.dart';
import '../../domain/repositories/crash_alert_repository.dart';
import '../data_sources/local/crash_alert_local_data_source.dart';
import '../models/emergency_contact_model.dart';

@LazySingleton(as: ICrashAlertRepository)
class CrashAlertRepositoryImpl implements ICrashAlertRepository {
  CrashAlertRepositoryImpl({
    required ICrashAlertLocalDataSource local,
    @ignoreParam int Function()? idSeed,
  }) : _local = local,
       _idSeed = idSeed ?? (() => DateTime.now().microsecondsSinceEpoch);

  final ICrashAlertLocalDataSource _local;
  final int Function() _idSeed;
  final AsyncLock _lock = AsyncLock();
  final _changes = StreamController<CrashAlertSettings>.broadcast();

  @override
  Stream<CrashAlertSettings> watchSettings() async* {
    yield await _read();
    yield* _changes.stream;
  }

  @override
  ResultFuture<CrashAlertSettings> settings() => guard(_read);

  @override
  ResultFuture<void> setEnabled({required bool enabled}) => guard(() async {
    await _local.writeEnabled(enabled: enabled);
    _changes.add(await _read());
  });

  @override
  ResultFuture<void> addContact({required AddContactParams params}) => guard(
    () => _lock.synchronized(() async {
      final name = params.name.trim();
      final number = ContactNumber.normalise(raw: params.number);
      final contacts = await _local.readContacts();
      if (name.isEmpty ||
          number == null ||
          contacts.length >= CrashAlertSettings.maxContacts) {
        throw const ValidationException();
      }
      await _local.writeContacts(
        contacts: [
          ...contacts,
          EmergencyContactModel(id: '${_idSeed()}', name: name, number: number),
        ],
      );
      _changes.add(await _read());
    }),
  );

  @override
  ResultFuture<void> removeContact({required String id}) => guard(
    () => _lock.synchronized(() async {
      final contacts = await _local.readContacts();
      await _local.writeContacts(
        contacts: [
          for (final contact in contacts)
            if (contact.id != id) contact,
        ],
      );
      _changes.add(await _read());
    }),
  );

  @override
  @disposeMethod
  Future<void> dispose() => _changes.close();

  Future<CrashAlertSettings> _read() async => CrashAlertSettings(
    enabled: _local.readEnabled(),
    contacts: [
      for (final contact in await _local.readContacts()) contact.toEntity(),
    ],
  );
}
