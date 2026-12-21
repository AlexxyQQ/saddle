import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/vehicle/data/preferences_vehicle_display_settings_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_display_settings.dart';

import '../../../../../helpers/in_memory_preferences_store.dart';

void main() {
  test('reads defaults and round-trips saved settings', () async {
    final prefs = InMemoryPreferencesStore();
    final store = PreferencesVehicleDisplaySettingsStore(prefs: prefs);
    expect(store.read(), const VehicleDisplaySettings());
    const settings = VehicleDisplaySettings(
      riderName: 'Ayaan',
      lineOne: '{time}',
      lineTwo: 'Hi',
      overspeedKmh: 60,
      showWeather: false,
      showPlace: false,
    );
    await store.save(settings: settings);
    expect(
      PreferencesVehicleDisplaySettingsStore(prefs: prefs).read(),
      settings,
    );
  });

  test('settings saved before the weather toggles keep both on', () async {
    final prefs = InMemoryPreferencesStore();
    await prefs.setString(
      key: PreferencesVehicleDisplaySettingsStore.displaySettingsKey,
      value: '{"rider_name":"Ayaan"}',
    );
    final settings = PreferencesVehicleDisplaySettingsStore(
      prefs: prefs,
    ).read();
    expect(settings.showWeather, isTrue);
    expect(settings.showPlace, isTrue);
  });

  test('corrupt settings raise a storage error', () async {
    final prefs = InMemoryPreferencesStore();
    await prefs.setString(
      key: PreferencesVehicleDisplaySettingsStore.displaySettingsKey,
      value: '[',
    );
    expect(
      () => PreferencesVehicleDisplaySettingsStore(prefs: prefs).read(),
      throwsA(isA<StorageException>()),
    );
  });

  test('ride assist settings round-trip and default for old data', () async {
    final prefs = InMemoryPreferencesStore();
    const settings = VehicleDisplaySettings(
      showTurns: false,
      showCaller: false,
      callButtons: false,
      rejectSms: true,
      rejectSmsText: 'On the scooter',
    );
    await PreferencesVehicleDisplaySettingsStore(
      prefs: prefs,
    ).save(settings: settings);
    expect(
      PreferencesVehicleDisplaySettingsStore(prefs: prefs).read(),
      settings,
    );
    await prefs.setString(
      key: PreferencesVehicleDisplaySettingsStore.displaySettingsKey,
      value: '{"rider_name":"Ayaan"}',
    );
    final old = PreferencesVehicleDisplaySettingsStore(prefs: prefs).read();
    expect(old.showTurns, isTrue);
    expect(old.showCaller, isTrue);
    expect(old.callButtons, isTrue);
    expect(old.rejectSms, isFalse);
    expect(old.rejectMessage, 'Riding now, will call you back.');
  });
}
