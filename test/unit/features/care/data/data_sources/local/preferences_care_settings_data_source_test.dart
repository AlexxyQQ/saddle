import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/care/data/data_sources/local/preferences_care_settings_data_source.dart';
import 'package:saddle/features/care/domain/entities/care_settings.dart';

import '../../../../../../helpers/in_memory_preferences_store.dart';

void main() {
  late InMemoryPreferencesStore prefs;
  late PreferencesCareSettingsDataSource source;

  setUp(() {
    prefs = InMemoryPreferencesStore();
    source = PreferencesCareSettingsDataSource(prefs: prefs);
  });

  test('has the documented defaults', () {
    expect(source.read(), const CareSettings());
    expect(source.read().lowFuelKm, 25);
    expect(source.notifiedOn(), isNull);
  });

  test('settings round-trip with the low fuel limit clamped', () async {
    await source.save(
      settings: const CareSettings(
        refuelDetect: false,
        lowFuelAlert: false,
        lowFuelKm: 90,
        reminders: false,
      ),
    );
    expect(
      source.read(),
      const CareSettings(
        refuelDetect: false,
        lowFuelAlert: false,
        lowFuelKm: 60,
        reminders: false,
      ),
    );
  });

  test('the notified day is remembered', () async {
    await source.setNotifiedOn(day: '2026-11-06');
    expect(source.notifiedOn(), '2026-11-06');
  });
}
