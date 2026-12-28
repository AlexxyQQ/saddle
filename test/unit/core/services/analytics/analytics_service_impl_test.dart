import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/analytics/data/analytics_destination_registry.dart';
import 'package:saddle/core/services/analytics/data/analytics_identity_store_impl.dart';
import 'package:saddle/core/services/analytics/data/analytics_queue_store_impl.dart';
import 'package:saddle/core/services/analytics/data/analytics_service_impl.dart';
import 'package:saddle/core/services/analytics/data/helpers/analytics_config.dart';
import 'package:saddle/core/services/analytics/data/helpers/analytics_sanitizer.dart';
import 'package:saddle/core/services/analytics/domain/analytics_identity.dart';
import 'package:saddle/core/services/analytics/domain/analytics_identity_store.dart';
import 'package:saddle/core/services/analytics/domain/analytics_rejected_exception.dart';
import 'package:saddle/core/services/analytics/domain/enums/analytics_event_type.dart';

import 'helpers/in_memory_analytics_storage.dart';
import 'helpers/recording_analytics_destination.dart';
import 'helpers/sequential_id_generator.dart';

void main() {
  late InMemoryAnalyticsStorage storage;
  late SequentialIdGenerator ids;
  late RecordingAnalyticsDestination destination;
  final services = <AnalyticsServiceImpl>[];

  AnalyticsServiceImpl build({
    AnalyticsConfig config = const AnalyticsConfig(
      enabled: true,
      baseBackoff: Duration.zero,
    ),
    List<RecordingAnalyticsDestination>? destinations,
    IAnalyticsIdentityStore? identityStore,
  }) {
    final service = AnalyticsServiceImpl(
      config: config,
      registry: AnalyticsDestinationRegistry(
        destinations: destinations ?? [destination],
      ),
      queueStore: AnalyticsQueueStoreImpl(storage: storage),
      identityStore:
          identityStore ?? AnalyticsIdentityStoreImpl(storage: storage),
      sanitizer: const AnalyticsSanitizer(),
      idGenerator: ids,
    );
    services.add(service);
    return service;
  }

  Iterable<String> queuedKeys() => storage.values.keys.where(
    (k) => k.startsWith(AnalyticsQueueStoreImpl.keyPrefix),
  );

  setUp(() {
    storage = InMemoryAnalyticsStorage();
    ids = SequentialIdGenerator();
    destination = RecordingAnalyticsDestination();
  });

  tearDown(() async {
    for (final service in services) {
      await service.dispose();
    }
    services.clear();
  });

  test('anonymous actions are delivered with an anonymous id', () async {
    final service = build();
    await service.initialize();

    service.trackAction(name: 'todo_create', parameters: {'count': 2});
    await service.flush();

    final event = destination.events.single;
    expect(event.type, AnalyticsEventType.action);
    expect(event.name, 'todo_create');
    expect(event.userId, isNull);
    expect(event.anonymousId, isNotEmpty);
    expect(event.parameters, {'count': 2});
    expect(event.correlationId, event.id);
  });

  test('events tracked before initialize are kept and delivered', () async {
    final service = build()..trackAction(name: 'early');
    await service.initialize();
    await service.flush();

    expect(destination.events.map((e) => e.name), ['early']);
  });

  test('each queued event keeps the identity it was tracked under', () async {
    final service = build();
    destination.failing = true;

    service.trackAction(name: 'before_sign_in');
    await service.identify(userId: 'user-42');
    service.trackAction(name: 'signed_in');
    await service.clearIdentity();
    service.trackAction(name: 'after_sign_out');
    await service.flush();

    destination.failing = false;
    await service.flush();

    final events = {for (final e in destination.events) e.name: e};
    expect(events['before_sign_in']!.userId, isNull);
    expect(events['signed_in']!.userId, 'user-42');
    expect(events['after_sign_out']!.userId, isNull);
    expect(
      events['signed_in']!.anonymousId,
      events['before_sign_in']!.anonymousId,
    );
    expect(
      events['after_sign_out']!.anonymousId,
      isNot(events['signed_in']!.anonymousId),
      reason: 'sign-out must unlink later events from the previous user',
    );
  });

  test(
    'clearIdentity keeps the anonymous id when nobody is signed in',
    () async {
      final service = build()..trackAction(name: 'one');
      await service.clearIdentity();
      service.trackAction(name: 'two');
      await service.flush();

      final [one, two] = destination.events;
      expect(two.anonymousId, one.anonymousId);
    },
  );

  test(
    'identify never throws: an e-mail or phone number keeps the identity',
    () async {
      final service = build();
      await service.identify(userId: 'user-1');

      await service.identify(userId: 'jane@example.com');
      service.trackAction(name: 'after_bad_identify');
      await service.identify(userId: '+9779812345678');
      await service.flush();

      expect(destination.events.single.userId, 'user-1');
      expect(
        storage.values.values.join(),
        isNot(contains('jane')),
        reason: 'the rejected value must not be persisted',
      );
    },
  );

  test('the session id changes with the identity, not per event', () async {
    final service = build()
      ..trackAction(name: 'one')
      ..trackAction(name: 'two');
    await service.identify(userId: 'user-1');
    service.trackAction(name: 'three');
    await service.flush();

    final [one, two, three] = destination.events;
    expect(two.sessionId, one.sessionId);
    expect(three.sessionId, isNot(one.sessionId));
  });

  test('destinations learn the user once per identity change', () async {
    final service = build();
    await service.initialize();
    await service.identify(userId: 'user-1');
    await service.identify(userId: 'user-1');
    await service.clearIdentity();
    await service.clearIdentity();

    expect(destination.userIds, [null, 'user-1', null]);
  });

  test('the identity survives a restart', () async {
    final first = build();
    await first.identify(userId: 'user-7');
    await first.dispose();

    final second = build()..trackAction(name: 'after_restart');
    await second.flush();

    expect(destination.events.single.userId, 'user-7');
  });

  test('a queue read retry merges the backlog with new events once', () async {
    destination.failing = true;
    final first = build()..trackAction(name: 'backlog');
    await first.flush();
    await first.dispose();

    storage.failKeys = true;
    final second = build()..trackAction(name: 'new_action');
    await second.identify(userId: 'user-42');
    expect(queuedKeys(), hasLength(2));
    storage.failKeys = false;
    destination.failing = false;
    await second.flush();
    expect(destination.events.map((e) => e.name), ['backlog', 'new_action']);
    expect(queuedKeys(), isEmpty);
  });

  test('undelivered events survive a restart and are delivered once', () async {
    destination.failing = true;
    final first = build()..trackAction(name: 'offline_action');
    await first.flush();
    await first.dispose();
    expect(queuedKeys(), hasLength(1));

    destination.failing = false;
    final second = build();
    await second.initialize();
    await second.flush();

    expect(destination.events.map((e) => e.name), ['offline_action']);
    expect(queuedKeys(), isEmpty);
  });

  test(
    'a failing destination does not cause duplicates in the others',
    () async {
      final healthy = RecordingAnalyticsDestination(id: 'healthy');
      final flaky = RecordingAnalyticsDestination(id: 'flaky')..failing = true;
      final service = build(destinations: [healthy, flaky])
        ..trackAction(name: 'tap');
      await service.flush();
      flaky.failing = false;
      await service.flush();
      await service.flush();

      expect(healthy.events, hasLength(1));
      expect(flaky.events, hasLength(1));
      expect(queuedKeys(), isEmpty);
    },
  );

  test('events are dropped after the maximum number of attempts', () async {
    destination.failing = true;
    final service = build(
      config: const AnalyticsConfig(
        enabled: true,
        baseBackoff: Duration.zero,
        maxAttempts: 2,
      ),
    )..trackAction(name: 'doomed');
    await service.flush();
    expect(queuedKeys(), hasLength(1));
    await service.flush();

    expect(queuedKeys(), isEmpty);
    destination.failing = false;
    await service.flush();
    expect(destination.events, isEmpty);
  });

  test('the queue keeps only the newest events beyond its bound', () async {
    destination.failing = true;
    final service =
        build(
            config: const AnalyticsConfig(
              enabled: true,
              baseBackoff: Duration.zero,
              maxQueueSize: 2,
            ),
          )
          ..trackAction(name: 'first')
          ..trackAction(name: 'second')
          ..trackAction(name: 'third');
    await service.flush();
    destination.failing = false;
    await service.flush();

    expect(destination.events.map((e) => e.name), ['second', 'third']);
  });

  test('events are sent in batches of the configured size', () async {
    final service =
        build(
            config: const AnalyticsConfig(
              enabled: true,
              baseBackoff: Duration.zero,
              batchSize: 2,
            ),
          )
          ..trackAction(name: 'a')
          ..trackAction(name: 'b')
          ..trackAction(name: 'c');
    await service.flush();

    expect(destination.batches.map((b) => b.length), [2, 1]);
  });

  test('new actions persist while a destination is still sending', () async {
    final sending = Completer<void>();
    final release = Completer<void>();
    destination.beforeSend = () {
      if (!sending.isCompleted) {
        sending.complete();
      }
      return release.future;
    };
    final service = build()..trackAction(name: 'first');
    final flushing = service.flush();
    try {
      await sending.future;
      service.trackAction(name: 'second');
      await pumpEventQueue();
      expect(queuedKeys(), hasLength(2));
    } finally {
      release.complete();
      await flushing;
    }
    await service.flush();
    expect(destination.events.map((event) => event.name), ['first', 'second']);
  });

  test('queued events are flushed on the configured interval', () {
    fakeAsync((async) {
      final service = build();
      try {
        unawaited(service.initialize());
        async.flushMicrotasks();
        service.trackAction(name: 'tick');
        async.flushMicrotasks();
        expect(destination.events, isEmpty);

        async.elapse(const Duration(seconds: 30));

        expect(destination.events.map((e) => e.name), ['tick']);
      } finally {
        unawaited(service.dispose());
        async.flushMicrotasks();
        services.remove(service);
      }
    });
  });

  group('delivery backoff', () {
    test('an outage does not burn attempts on back-to-back flushes', () async {
      destination.failing = true;
      final service = build(
        config: const AnalyticsConfig(
          enabled: true,
          maxAttempts: 2,
          baseBackoff: Duration(hours: 1),
        ),
      )..trackAction(name: 'offline');
      await service.flush();
      await service.flush();
      await service.flush();

      expect(destination.attempts, 1);
      expect(queuedKeys(), hasLength(1));
    });

    test('delivery is retried once the cooldown has passed', () async {
      destination.failing = true;
      final service = build(
        config: const AnalyticsConfig(
          enabled: true,
          baseBackoff: Duration(milliseconds: 40),
        ),
      )..trackAction(name: 'offline');
      await service.flush();
      expect(destination.attempts, 1);

      destination.failing = false;
      await service.flush();
      expect(destination.attempts, 1);

      await Future<void>.delayed(const Duration(milliseconds: 80));
      await service.flush();
      expect(destination.events.map((e) => e.name), ['offline']);
    });

    test('a full batch does not flush while a destination backs off', () async {
      destination.failing = true;
      final service = build(
        config: const AnalyticsConfig(
          enabled: true,
          batchSize: 2,
          baseBackoff: Duration(hours: 1),
        ),
      )..trackAction(name: 'a');
      await service.flush();
      expect(destination.attempts, 1);

      service
        ..trackAction(name: 'b')
        ..trackAction(name: 'c');
      await pumpEventQueue();

      expect(destination.attempts, 1);
    });

    test('a rejected (4xx) batch is dropped and later batches flow', () async {
      destination.failWith = (batch) => batch.any((e) => e.name == 'poison')
          ? const AnalyticsRejectedException(statusCode: 400)
          : null;
      final service =
          build(
              config: const AnalyticsConfig(
                enabled: true,
                batchSize: 1,
                baseBackoff: Duration(hours: 1),
              ),
            )
            ..trackAction(name: 'poison')
            ..trackAction(name: 'good_one')
            ..trackAction(name: 'good_two');
      await service.flush();
      await service.flush();

      expect(destination.events.map((e) => e.name), ['good_one', 'good_two']);
      expect(queuedKeys(), isEmpty);
    });
  });

  group('identity changes', () {
    test('queued events are flushed before the identity switches', () async {
      final service = build()..trackAction(name: 'session_tail');
      await service.identify(userId: 'user-1');
      service.trackAction(name: 'signed_in');
      await service.clearIdentity();

      expect(destination.log.where((e) => !e.startsWith('user:null')), [
        'send:session_tail',
        'user:user-1',
        'send:signed_in',
      ]);
      expect(destination.log.last, 'user:null');
    });

    test('a flush that hangs does not block identify forever', () {
      fakeAsync((async) {
        final release = Completer<void>();
        destination.beforeSend = () => release.future;
        final service = build()..trackAction(name: 'stuck');
        var done = false;
        unawaited(service.identify(userId: 'user-1').then((_) => done = true));
        async.elapse(const Duration(seconds: 1));
        expect(done, isFalse);
        async.elapse(const Duration(seconds: 2));
        expect(done, isTrue);
        release.complete();
        async.flushMicrotasks();
        unawaited(service.dispose());
        async.flushMicrotasks();
        services.remove(service);
      });
    });

    test('a destination that never answers setUserId is skipped', () {
      fakeAsync((async) {
        destination.onSetUserId = () => Completer<void>().future;
        final service = build();
        var done = false;
        unawaited(service.identify(userId: 'user-1').then((_) => done = true));
        async.elapse(const Duration(seconds: 10));
        expect(done, isTrue);
        unawaited(service.dispose());
        async.flushMicrotasks();
        services.remove(service);
      });
    });

    test(
      'a failing identity read never overwrites the stored identity',
      () async {
        final store = _ThrowingIdentityStore();
        final service = build(identityStore: store)..trackAction(name: 'tap');
        await service.flush();

        expect(store.writes, isEmpty);
        expect(destination.events.single.anonymousId, isNotEmpty);
      },
    );
  });

  group('errors', () {
    test('an explicit correlation id links the error to its action', () async {
      final service = build();
      final actionId = service.trackAction(name: 'todo_create');
      service
        ..trackAction(name: 'unrelated')
        ..trackError(
          source: 'todo_create',
          error: const Failure(
            messageKey: 'common.errors.network.noInternet',
            type: FailureType.network,
          ),
          correlationId: actionId,
        );
      await service.flush();

      final error = destination.events.last;
      expect(error.type, AnalyticsEventType.error);
      expect(error.name, 'app_error');
      expect(error.correlationId, actionId);
      expect(error.parameters, {
        'error_type': 'failure_network',
        'error_key': 'common.errors.network.noInternet',
        'error_source': 'todo_create',
        'fatal': false,
      });
    });

    test('an error without a correlation id stands alone', () async {
      final service = build()
        ..trackAction(name: 'tap')
        ..trackError(source: 'zone', error: StateError('x'), fatal: true);
      await service.flush();

      expect(destination.events.last.correlationId, isNull);
      expect(destination.events.last.parameters['fatal'], isTrue);
      expect(destination.events.last.parameters['error_type'], 'state');
    });

    test('app exceptions are classified by a stable category', () async {
      final service = build()
        ..trackError(source: 'api', error: const NetworkException());
      await service.flush();

      expect(destination.events.single.parameters['error_type'], 'app_network');
    });

    test('error messages are never recorded', () async {
      final service = build()
        ..trackError(
          source: 'guard',
          error: Exception('jane@example.com sent token abc'),
        );
      await service.flush();

      final values = destination.events.single.parameters.values.join(' ');
      expect(values, isNot(contains('jane')));
      expect(values, isNot(contains('token')));
    });
  });

  test('screen views carry only the route name', () async {
    final service = build()..trackScreen(name: 'TodoListRoute');
    await service.flush();

    final event = destination.events.single;
    expect(event.type, AnalyticsEventType.screen);
    expect(event.name, 'screen_view');
    expect(event.parameters, {'screen_name': 'TodoListRoute'});
  });

  test('disabled analytics stores and sends nothing', () async {
    final service = build(config: const AnalyticsConfig(enabled: false));
    await service.initialize();
    service.trackAction(name: 'tap');
    await service.identify(userId: 'user-1');
    await service.flush();

    expect(destination.attempts, 0);
    expect(storage.values, isEmpty);
  });

  test('storage failures never reach callers', () async {
    storage.failWrites = true;
    final service = build();

    await service.initialize();
    service.trackAction(name: 'tap');
    await service.identify(userId: 'user-1');
    await service.flush();

    expect(destination.events.single.userId, isNull);
  });

  test('the persisted identity is the one events are stamped with', () async {
    final service = build();
    await service.identify(userId: 'user-9');

    final stored = await AnalyticsIdentityStoreImpl(storage: storage).read();
    expect(stored, isA<AnalyticsIdentity>());
    expect(stored!.userId, 'user-9');
  });
}

class _ThrowingIdentityStore implements IAnalyticsIdentityStore {
  final List<AnalyticsIdentity> writes = [];

  @override
  Future<AnalyticsIdentity?> read() async =>
      throw const StorageException(debugMessage: 'read failed');

  @override
  Future<void> write({required AnalyticsIdentity identity}) async =>
      writes.add(identity);
}
