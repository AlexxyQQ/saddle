import '../../../domain/entities/geo_fix.dart';
import '../../enums/location_signal.dart';

abstract interface class IRidePlaceDataSource {
  Stream<GeoFix> watchFixes();
  Stream<LocationSignal> watchSignals();
  bool canReopenFixes();
  Future<GeoFix?> currentFix();
  Future<String?> placeHere();
}
