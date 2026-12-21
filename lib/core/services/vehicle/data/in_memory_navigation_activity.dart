import 'dart:async';

import 'package:injectable/injectable.dart';

import '../domain/navigation_activity.dart';

@LazySingleton(as: INavigationActivity)
class InMemoryNavigationActivity implements INavigationActivity {
  final _changes = StreamController<bool>.broadcast(sync: true);
  bool _active = false;

  @override
  bool get active => _active;

  @override
  Stream<bool> get changes => _changes.stream;

  @override
  void update({required bool active}) {
    if (_active == active) {
      return;
    }
    _active = active;
    _changes.add(active);
  }
}
