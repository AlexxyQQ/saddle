import '../../../../core/services/vehicle/domain/entities/nav_step.dart';

abstract interface class INavigationSession {
  NavStep? get current;

  Stream<NavStep?> watch();

  void start();

  Future<void> stop();
}
