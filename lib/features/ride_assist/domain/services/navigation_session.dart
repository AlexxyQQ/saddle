import '../../../../core/services/vehicle/domain/entities/nav_step.dart';

abstract interface class INavigationSession {
  NavStep? get current;

  Stream<NavStep?> watch();

  Future<void> guide({required NavStep step});

  Future<void> endGuidance();

  void start();

  Future<void> stop();

  Future<void> dispose();
}
