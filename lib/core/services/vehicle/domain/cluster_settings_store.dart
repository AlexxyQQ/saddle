abstract interface class IClusterSettingsStore {
  int? get brightnessLevel;

  bool? get turnSignalCutoff;

  Future<void> setBrightnessLevel({required int level});

  Future<void> setTurnSignalCutoff({required bool enabled});
}
