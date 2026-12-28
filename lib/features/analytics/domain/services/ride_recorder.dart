import '../../../../core/services/vehicle/domain/enums/ride_location_state.dart';
import '../entities/ride_track.dart';
import '../enums/location_fix.dart';

abstract interface class IRideRecorder {
  bool get isRecording;

  LocationFix get locationFix;

  Stream<bool> watchRecording();

  Stream<LocationFix> watchLocationFix();

  Stream<RideLocationState> watchLocation();

  Stream<RideTrack> watchTrack();

  void start();

  Future<void> stop();

  Future<void> dispose();
}
