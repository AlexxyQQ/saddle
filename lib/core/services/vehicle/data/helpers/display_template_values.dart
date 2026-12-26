import '../../domain/entities/ambient_conditions.dart';
import '../../domain/entities/now_playing.dart';
import '../../domain/entities/phone_status.dart';
import '../../domain/entities/range_estimate.dart';
import '../../domain/entities/social_counts.dart';
import '../../domain/entities/vehicle_display_settings.dart';
import '../../domain/entities/vehicle_telemetry.dart';
import '../../domain/enums/display_token.dart';
import '../../domain/enums/vehicle_model.dart';

abstract final class DisplayTemplateValues {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String? rangeText({required RangeEstimate? range}) =>
      range == null ? null : '${range.km} km';

  static Map<DisplayToken, String?> build({
    required VehicleDisplaySettings settings,
    required VehicleTelemetry telemetry,
    required PhoneStatus phone,
    required VehicleModel model,
    required DateTime now,
    AmbientConditions ambient = const AmbientConditions(),
    RangeEstimate? range,
    String? caller,
    NowPlaying? track,
    SocialCounts social = const SocialCounts(),
  }) {
    final song = track != null && track.shown ? track : null;
    final temperature = ambient.temperatureC;
    final hour = now.hour % 12;
    final minute = now.minute.toString().padLeft(2, '0');
    final fuel =
        telemetry.fuelGauge(model: model) ??
        telemetry.fuelPercent(model: model);
    return {
      DisplayToken.rider: settings.riderName,
      DisplayToken.caller: caller,
      DisplayToken.time:
          '${hour == 0 ? 12 : hour} $minute ${now.hour >= 12 ? 'PM' : 'AM'}',
      DisplayToken.date: '${now.day} ${_months[now.month - 1]}',
      DisplayToken.battery: '${phone.batteryPercent}',
      DisplayToken.temp: temperature == null ? null : '${temperature}C',
      DisplayToken.weather: ambient.description,
      DisplayToken.aqi: ambient.aqi?.toString(),
      DisplayToken.place: ambient.place,
      DisplayToken.song: song?.title,
      DisplayToken.artist: song?.artist,
      DisplayToken.speed: telemetry.speedKmh?.toString(),
      DisplayToken.odo: telemetry.odometerKm?.floor().toString(),
      DisplayToken.trip: telemetry.tripKm?.floor().toString(),
      DisplayToken.range: (range?.km ?? telemetry.rangeKm)?.toString(),
      DisplayToken.fuel: fuel?.toString(),
      DisplayToken.mileage: telemetry.averageEconomyKmpl?.toString(),
      DisplayToken.whatsapp: social.whatsappMessages > 0
          ? '${social.whatsappMessages}'
          : null,
      DisplayToken.missed: phone.missedCalls > 0
          ? '${phone.missedCalls}'
          : null,
    };
  }
}
