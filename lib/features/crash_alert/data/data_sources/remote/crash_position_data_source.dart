import '../../../domain/entities/crash_position.dart';

abstract interface class ICrashPositionDataSource {
  Stream<CrashPosition> fixes();

  Future<CrashPosition?> lastKnown();
}
