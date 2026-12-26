import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/enums/failure_type.dart';
import 'package:saddle/core/error/typedef.dart';
import 'package:saddle/features/crash_alert/data/repositories/crash_alert_repository_impl.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_alert_settings.dart';
import 'package:saddle/features/crash_alert/domain/params/add_contact_params.dart';

import '../helpers/crash_fakes.dart';

void main() {
  late FakeCrashLocal local;
  late CrashAlertRepositoryImpl repository;
  var seed = 0;

  setUp(() {
    local = FakeCrashLocal();
    seed = 0;
    repository = CrashAlertRepositoryImpl(local: local, idSeed: () => ++seed);
  });

  ResultFuture<void> add(String name, String number) => repository.addContact(
    params: AddContactParams(name: name, number: number),
  );

  test('starts off with no contacts', () async {
    final settings = (await repository.settings()).getOrElse(
      (_) => const CrashAlertSettings(),
    );

    expect(settings.enabled, isFalse);
    expect(settings.contacts, isEmpty);
  });

  test('stores the switch', () async {
    await repository.setEnabled(enabled: true);

    expect(local.enabled, isTrue);
    expect(
      (await repository.settings())
          .getOrElse((_) => const CrashAlertSettings())
          .enabled,
      isTrue,
    );
  });

  test('adds a contact with a trimmed name and a normalised number', () async {
    await add('  Mum ', '984-100 0001');

    final contact = local.contacts.single;
    expect(contact.name, 'Mum');
    expect(contact.number, '9841000001');
    expect(contact.id, '1');
  });

  test('refuses an empty name or a bad number', () async {
    final noName = await repository.addContact(
      params: const AddContactParams(name: ' ', number: '9841000001'),
    );
    final badNumber = await repository.addContact(
      params: const AddContactParams(name: 'Mum', number: 'abc'),
    );

    expect(noName.isLeft(), isTrue);
    expect(badNumber.isLeft(), isTrue);
    expect(local.contacts, isEmpty);
  });

  test('refuses a sixth contact', () async {
    for (var i = 0; i < CrashAlertSettings.maxContacts; i++) {
      await add('Person $i', '98410000$i$i');
    }

    final result = await add('One too many', '9841999999');

    expect(local.contacts, hasLength(CrashAlertSettings.maxContacts));
    expect(result.isLeft(), isTrue);
  });

  test('removes a contact by id', () async {
    await add('Mum', '9841000001');
    await add('Sam', '9841000002');
    await repository.removeContact(id: '1');

    expect(local.contacts.map((c) => c.name), ['Sam']);
  });

  test('watchSettings emits the current value and then every change', () async {
    final emitted = <CrashAlertSettings>[];
    final subscription = repository.watchSettings().listen(emitted.add);
    await Future<void>.delayed(Duration.zero);
    await repository.setEnabled(enabled: true);
    await add('Mum', '9841000001');
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();

    expect(emitted.map((s) => s.enabled), [false, true, true]);
    expect(emitted.last.contacts.single.name, 'Mum');
  });

  test('a validation failure has the validation type', () async {
    final result = await add('', '');

    expect(
      result.fold((failure) => failure.type, (_) => null),
      FailureType.validation,
    );
  });
}
