import '../entities/guidance_snapshot.dart';
import '../params/start_guidance_params.dart';

abstract interface class INavigationGuidance {
  GuidanceSnapshot get current;

  Stream<GuidanceSnapshot> watch();

  Future<void> start({required StartGuidanceParams params});

  Future<void> stop();

  Future<void> dispose();
}
