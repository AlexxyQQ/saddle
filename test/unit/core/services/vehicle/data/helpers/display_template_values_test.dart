import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/display_template_values.dart';
import 'package:saddle/core/services/vehicle/domain/display_template.dart';
import 'package:saddle/core/services/vehicle/domain/entities/ambient_conditions.dart';
import 'package:saddle/core/services/vehicle/domain/entities/now_playing.dart';
import 'package:saddle/core/services/vehicle/domain/entities/phone_status.dart';
import 'package:saddle/core/services/vehicle/domain/entities/range_estimate.dart';
import 'package:saddle/core/services/vehicle/domain/entities/social_counts.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/display_token.dart';
import 'package:saddle/core/services/vehicle/domain/enums/range_source.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  Map<String, String?> build({
    DateTime? now,
    PhoneStatus phone = const PhoneStatus(batteryPercent: 64, missedCalls: 2),
  }) {
    final values = DisplayTemplateValues.build(
      settings: const VehicleDisplaySettings(riderName: 'Ayaan'),
      telemetry: const VehicleTelemetry(
        speedKmh: 42,
        odometerTenths: 17189,
        tripTenths: 123,
        rangeKm: 150,
        fuelStep: 4,
        averageEconomyKmpl: 48,
      ),
      phone: phone,
      model: VehicleModel.ntorqSmartXonnect,
      now: now ?? DateTime(2026, 11, 4, 21, 5),
    );
    return {for (final e in values.entries) e.key.key: e.value};
  }

  test('fills live values without dots or colons', () {
    expect(build(), {
      'rider': 'Ayaan',
      'caller': null,
      'time': '9 05 PM',
      'date': '4 Nov',
      'battery': '64',
      'temp': null,
      'weather': null,
      'aqi': null,
      'place': null,
      'song': null,
      'artist': null,
      'speed': '42',
      'odo': '1718',
      'trip': '12',
      'range': '150',
      'fuel': '4',
      'mileage': '48',
      'whatsapp': null,
      'missed': '2',
    });
  });

  test('midnight reads as 12 AM and zero missed calls is empty', () {
    final values = build(
      now: DateTime(2026, 1, 1, 0, 7),
      phone: const PhoneStatus(),
    );
    expect(values['time'], '12 07 AM');
    expect(values['missed'], isNull);
  });

  test('a template renders against the values', () {
    final values = DisplayTemplateValues.build(
      settings: const VehicleDisplaySettings(riderName: 'Ayaan'),
      telemetry: const VehicleTelemetry(),
      phone: const PhoneStatus(batteryPercent: 80),
      model: VehicleModel.ntorqU812,
      now: DateTime(2026, 11, 4, 9, 30),
    );
    expect(
      DisplayTemplate.render(
        template: '{caller|rider} {battery} {odo}',
        values: values,
      ),
      'Ayaan 80',
    );
  });

  test('weather tokens come from the ambient conditions', () {
    final values = DisplayTemplateValues.build(
      settings: const VehicleDisplaySettings(),
      telemetry: const VehicleTelemetry(),
      phone: const PhoneStatus(),
      model: VehicleModel.ntorqU812,
      now: DateTime(2026, 11, 4, 9, 30),
      ambient: const AmbientConditions(
        temperatureC: 27,
        description: 'Cloudy',
        aqi: 84,
        place: 'Indiranagar',
      ),
    );
    expect(
      DisplayTemplate.render(
        template: '{temp} {weather} AQI {aqi} {place}',
        values: values,
      ),
      '27C Cloudy AQI 84 Indiranagar',
    );
  });

  group('song tokens', () {
    String render(NowPlaying? track) => DisplayTemplate.render(
      template: '{song} {artist}',
      values: DisplayTemplateValues.build(
        settings: const VehicleDisplaySettings(),
        telemetry: const VehicleTelemetry(),
        phone: const PhoneStatus(),
        model: VehicleModel.ntorqU812,
        now: DateTime(2026, 11, 4, 9, 30),
        track: track,
      ),
    );

    test('fill from the playing track', () {
      expect(
        render(
          const NowPlaying(title: 'Hello', artist: 'Adele', playing: true),
        ),
        'Hello Adele',
      );
    });

    test('stay empty while the player is paused', () {
      expect(render(const NowPlaying(title: 'Hello', artist: 'Adele')), '');
      expect(render(null), '');
    });
  });

  group('range token', () {
    Map<DisplayToken, String?> values({
      VehicleTelemetry telemetry = const VehicleTelemetry(),
      RangeEstimate? range,
    }) => DisplayTemplateValues.build(
      settings: const VehicleDisplaySettings(),
      telemetry: telemetry,
      phone: const PhoneStatus(),
      model: VehicleModel.ntorqU812,
      now: DateTime(2026, 11, 4, 9, 30),
      range: range,
    );

    test('uses the estimate when the cluster sends none', () {
      expect(
        values(
          range: const RangeEstimate(km: 142, source: RangeSource.profile),
        )[DisplayToken.range],
        '142',
      );
    });

    test('prefers the estimate over the raw cluster value', () {
      expect(
        values(
          telemetry: const VehicleTelemetry(rangeKm: 90),
          range: const RangeEstimate(km: 90, source: RangeSource.cluster),
        )[DisplayToken.range],
        '90',
      );
    });

    test('falls back to the cluster value without an estimate', () {
      expect(
        values(
          telemetry: const VehicleTelemetry(rangeKm: 77),
        )[DisplayToken.range],
        '77',
      );
      expect(values()[DisplayToken.range], isNull);
    });
  });

  test('whatsapp token uses the unread whatsapp message count', () {
    final values = DisplayTemplateValues.build(
      settings: const VehicleDisplaySettings(),
      telemetry: const VehicleTelemetry(),
      phone: const PhoneStatus(),
      model: VehicleModel.ntorqU812,
      now: DateTime(2026, 11, 4, 9, 30),
      social: const SocialCounts(whatsappMessages: 4, whatsappChats: 2),
    );
    expect(values[DisplayToken.whatsapp], '4');
    expect(
      DisplayTemplate.render(template: 'WA {whatsapp}', values: values),
      'WA 4',
    );
  });
}
