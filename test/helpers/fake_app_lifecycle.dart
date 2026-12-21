import 'dart:async';

import 'package:saddle/core/services/lifecycle/domain/app_lifecycle.dart';
import 'package:saddle/core/services/lifecycle/domain/enums/app_lifecycle_status.dart';

class FakeAppLifecycle implements IAppLifecycle {
  final _changes = StreamController<AppLifecycleStatus>.broadcast(sync: true);

  @override
  AppLifecycleStatus? current;

  @override
  Stream<AppLifecycleStatus> get changes => _changes.stream;

  bool get hasListener => _changes.hasListener;

  void emit(AppLifecycleStatus status) {
    current = status;
    _changes.add(status);
  }

  @override
  Future<void> dispose() => _changes.close();
}
