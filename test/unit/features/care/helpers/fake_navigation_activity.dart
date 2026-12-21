import 'package:saddle/core/services/vehicle/domain/navigation_activity.dart';

class FakeNavigationActivity implements INavigationActivity {
  @override
  bool active = false;

  @override
  Stream<bool> get changes => const Stream.empty();

  @override
  void update({required bool active}) => this.active = active;
}
