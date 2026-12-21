import 'care_item.dart';

enum ServiceWork {
  engineOilChange(careItem: CareItem.engineOil),
  oilFilterClean,
  gearOilChange,
  airFilterClean,
  airFilterReplace(careItem: CareItem.airFilter),
  sparkPlugCheck,
  sparkPlugReplace(careItem: CareItem.sparkPlug),
  cvtInspection,
  chainCare,
  brakeCheck,
  tyreCheck,
  batteryCheck,
  lightsCheck,
  fuelSystemClean,
  evBatteryHealth,
  evSoftware;

  const ServiceWork({this.careItem});

  final CareItem? careItem;
}
