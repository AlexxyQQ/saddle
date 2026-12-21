import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:injectable/injectable.dart';

import '../domain/app_lifecycle.dart';
import '../domain/enums/app_lifecycle_status.dart';

@LazySingleton(as: IAppLifecycle)
class FlutterAppLifecycle with WidgetsBindingObserver implements IAppLifecycle {
  late final StreamController<AppLifecycleStatus> _changes =
      StreamController<AppLifecycleStatus>.broadcast(
        sync: true,
        onListen: () => WidgetsBinding.instance.addObserver(this),
        onCancel: () => WidgetsBinding.instance.removeObserver(this),
      );

  @override
  AppLifecycleStatus? get current {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null ? null : statusOf(state: state);
  }

  @override
  Stream<AppLifecycleStatus> get changes => _changes.stream;

  static AppLifecycleStatus statusOf({required AppLifecycleState state}) =>
      switch (state) {
        AppLifecycleState.detached => AppLifecycleStatus.detached,
        AppLifecycleState.resumed => AppLifecycleStatus.resumed,
        AppLifecycleState.inactive => AppLifecycleStatus.inactive,
        AppLifecycleState.hidden => AppLifecycleStatus.hidden,
        AppLifecycleState.paused => AppLifecycleStatus.paused,
      };

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _changes.add(statusOf(state: state));

  @override
  @disposeMethod
  Future<void> dispose() => _changes.close();
}
