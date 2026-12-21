import 'dart:async';

import 'package:injectable/injectable.dart';

import '../domain/entities/ride_activity.dart';
import '../domain/ride_activity_store.dart';

@LazySingleton(as: IRideActivityStore)
class InMemoryRideActivityStore implements IRideActivityStore {
  final _changes = StreamController<RideActivity>.broadcast(sync: true);
  RideActivity _current = const RideActivity();

  @override
  RideActivity get current => _current;

  @override
  Stream<RideActivity> get changes => _changes.stream;

  @override
  void update({required RideActivity activity}) {
    if (_current == activity) {
      return;
    }
    _current = activity;
    _changes.add(activity);
  }
}
