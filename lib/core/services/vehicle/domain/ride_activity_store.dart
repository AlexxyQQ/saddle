import 'entities/ride_activity.dart';

abstract interface class IRideActivityStore {
  RideActivity get current;

  Stream<RideActivity> get changes;

  void update({required RideActivity activity});
}
