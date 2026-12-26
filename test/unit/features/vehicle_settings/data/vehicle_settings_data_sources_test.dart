import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/vehicle/data/preferences_paired_vehicle_store.dart';
import 'package:saddle/core/services/vehicle/data/preferences_vehicle_display_settings_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/preferences_vehicle_settings_data_source.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/remote/link_vehicle_display_data_source.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/vehicle_display_info.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/vehicle_settings.dart';

import '../../../../helpers/in_memory_preferences_store.dart';

class _Link extends Mock implements IVehicleLink {}

void main() {
  group('PreferencesVehicleSettingsDataSource', () {
    late InMemoryPreferencesStore prefs;
    late PreferencesPairedVehicleStore paired;
    late PreferencesVehicleDisplaySettingsStore display;
    late PreferencesVehicleSettingsDataSource source;
    setUp(() {
      prefs = InMemoryPreferencesStore();
      paired = PreferencesPairedVehicleStore(prefs: prefs);
      display = PreferencesVehicleDisplaySettingsStore(prefs: prefs);
      source = PreferencesVehicleSettingsDataSource(
        pairedStore: paired,
        displayStore: display,
      );
    });

    test('nothing paired reads as empty and cannot be saved', () async {
      expect(source.read(), isNull);
      await expectLater(
        source.save(settings: const VehicleSettings(vehicleName: 'x')),
        throwsA(isA<CacheMissException>()),
      );
    });

    test('weather and place toggles are stored with the display', () async {
      await paired.save(
        vehicle: const PairedVehicle(address: 'a', name: 'LCD'),
      );
      await source.save(
        settings: const VehicleSettings(
          vehicleName: 'LCD',
          showWeather: false,
          showPlace: false,
        ),
      );
      expect(
        display.read(),
        const VehicleDisplaySettings(showWeather: false, showPlace: false),
      );
      expect(source.read()?.showWeather, isFalse);
      expect(source.read()?.showPlace, isFalse);
    });

    test('combines the paired vehicle and display settings', () async {
      await paired.save(
        vehicle: const PairedVehicle(address: 'a', name: 'LCD'),
      );
      await source.save(
        settings: const VehicleSettings(
          vehicleName: 'LCD',
          model: VehicleModel.raider,
          riderName: ' Ayaan ',
          lineOne: 'Hi',
          overspeedKmh: 70,
        ),
      );
      expect(
        paired.read(),
        const PairedVehicle(
          address: 'a',
          name: 'LCD',
          model: VehicleModel.raider,
        ),
      );
      expect(
        display.read(),
        const VehicleDisplaySettings(
          riderName: 'Ayaan',
          lineOne: 'Hi',
          overspeedKmh: 70,
        ),
      );
      expect(
        source.read(),
        const VehicleSettings(
          vehicleName: 'LCD',
          model: VehicleModel.raider,
          riderName: 'Ayaan',
          lineOne: 'Hi',
          overspeedKmh: 70,
        ),
      );
    });

    test('Auto clears the detected flag', () async {
      await paired.save(
        vehicle: const PairedVehicle(
          address: 'a',
          name: 'LCD',
          model: VehicleModel.ntorqSmartXonnect,
          detected: true,
        ),
      );
      await source.save(
        settings: const VehicleSettings(vehicleName: 'LCD', detected: true),
      );
      expect(paired.read(), const PairedVehicle(address: 'a', name: 'LCD'));
    });
  });

  group('LinkVehicleDisplayDataSource', () {
    late _Link link;
    late StreamController<VehicleLinkStatus> statuses;
    late StreamController<VehicleModel> models;
    late StreamController<VehicleTelemetry> telemetry;
    var status = VehicleLinkStatus.disconnected;
    var model = VehicleModel.fallback;
    var data = const VehicleTelemetry();
    setUp(() {
      link = _Link();
      statuses = StreamController.broadcast(sync: true);
      models = StreamController.broadcast(sync: true);
      telemetry = StreamController.broadcast(sync: true);
      status = VehicleLinkStatus.disconnected;
      model = VehicleModel.fallback;
      data = const VehicleTelemetry();
      when(() => link.status).thenAnswer((_) => statuses.stream);
      when(() => link.models).thenAnswer((_) => models.stream);
      when(() => link.telemetry).thenAnswer((_) => telemetry.stream);
      when(() => link.currentStatus).thenAnswer((_) => status);
      when(() => link.currentModel).thenAnswer((_) => model);
      when(() => link.currentTelemetry).thenAnswer((_) => data);
      when(() => link.reloadVehicle()).thenAnswer((_) async {});
      when(() => link.sendDisplayText()).thenAnswer((_) async {});
    });
    tearDown(() async {
      await statuses.close();
      await models.close();
      await telemetry.close();
    });

    test('watch reports the model, link and display identity', () async {
      final source = LinkVehicleDisplayDataSource(link: link);
      final seen = <VehicleDisplayInfo>[];
      final sub = source.watch().listen(seen.add);
      await pumpEventQueue();
      status = VehicleLinkStatus.connected;
      statuses.add(status);
      model = VehicleModel.ntorqSmartXonnect;
      models.add(model);
      data = const VehicleTelemetry(
        vehicleModelCode: 0x27,
        softwareVersion: 12,
      );
      telemetry
        ..add(data)
        ..add(data);
      await pumpEventQueue();
      expect(seen, const [
        VehicleDisplayInfo(model: VehicleModel.fallback),
        VehicleDisplayInfo(model: VehicleModel.fallback, connected: true),
        VehicleDisplayInfo(
          model: VehicleModel.ntorqSmartXonnect,
          connected: true,
        ),
        VehicleDisplayInfo(
          model: VehicleModel.ntorqSmartXonnect,
          connected: true,
          modelCode: 0x27,
          softwareVersion: 12,
        ),
      ]);
      await sub.cancel();
      expect(statuses.hasListener, isFalse);
    });

    test('reload and send go to the link', () async {
      final source = LinkVehicleDisplayDataSource(link: link);
      await source.reload();
      await source.sendText();
      verify(() => link.reloadVehicle()).called(1);
      verify(() => link.sendDisplayText()).called(1);
    });
  });

  test('ride assist settings are stored with the display', () async {
    final prefs = InMemoryPreferencesStore();
    final paired = PreferencesPairedVehicleStore(prefs: prefs);
    final display = PreferencesVehicleDisplaySettingsStore(prefs: prefs);
    final source = PreferencesVehicleSettingsDataSource(
      pairedStore: paired,
      displayStore: display,
    );
    await paired.save(
      vehicle: const PairedVehicle(address: 'a', name: 'LCD'),
    );
    await source.save(
      settings: const VehicleSettings(
        vehicleName: 'LCD',
        showTurns: false,
        showCaller: false,
        callButtons: false,
        rejectSms: true,
        nativeMusic: true,
        messageCounts: true,
        rejectSmsText: '  On the scooter  ',
      ),
    );
    expect(
      display.read(),
      const VehicleDisplaySettings(
        showTurns: false,
        showCaller: false,
        callButtons: false,
        rejectSms: true,
        nativeMusic: true,
        messageCounts: true,
        rejectSmsText: 'On the scooter',
      ),
    );
    expect(display.read().rejectMessage, 'On the scooter');
    final read = source.read()!;
    expect(read.showTurns, isFalse);
    expect(read.showCaller, isFalse);
    expect(read.callButtons, isFalse);
    expect(read.rejectSms, isTrue);
    expect(read.nativeMusic, isTrue);
    expect(read.messageCounts, isTrue);
    expect(read.rejectSmsText, 'On the scooter');
  });
}
