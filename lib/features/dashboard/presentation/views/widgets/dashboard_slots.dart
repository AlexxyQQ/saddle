import 'package:flutter/widgets.dart';

class DashboardSlots extends InheritedWidget {
  const DashboardSlots({
    required super.child,
    this.vehicle,
    this.notice,
    this.care,
    this.missedRide,
    this.navigation,
    this.vehicleStatus,
    super.key,
  });

  final Widget? vehicle;
  final Widget? notice;
  final Widget? care;
  final Widget? missedRide;
  final Widget? navigation;
  final Widget? vehicleStatus;

  static DashboardSlots? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DashboardSlots>();

  @override
  bool updateShouldNotify(DashboardSlots oldWidget) =>
      vehicle != oldWidget.vehicle ||
      notice != oldWidget.notice ||
      care != oldWidget.care ||
      missedRide != oldWidget.missedRide ||
      navigation != oldWidget.navigation ||
      vehicleStatus != oldWidget.vehicleStatus;
}
