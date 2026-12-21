enum CareItem {
  engineOil(code: 'ENGINE_OIL', defaultEveryKm: 3000, displayName: 'OIL'),
  airFilter(code: 'AIR_FILTER', defaultEveryKm: 12000, displayName: 'FILTER'),
  brakes(code: 'BRAKES', defaultEveryKm: 6000, displayName: 'BRAKES'),
  sparkPlug(code: 'SPARK_PLUG', defaultEveryKm: 12000, displayName: 'PLUG'),
  insurance(code: 'INSURANCE', displayName: 'INSURANCE'),
  puc(code: 'PUC', displayName: 'PUC');

  const CareItem({
    required this.code,
    required this.displayName,
    this.defaultEveryKm,
  });

  final String code;
  final String displayName;
  final int? defaultEveryKm;

  bool get byDate => defaultEveryKm == null;

  bool get forEv => this == CareItem.brakes || this == CareItem.insurance;

  static CareItem? fromCode({required String code}) =>
      CareItem.values.where((item) => item.code == code).firstOrNull;
}
