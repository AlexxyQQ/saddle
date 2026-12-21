import 'package:flutter/widgets.dart';

class DashboardSlots extends InheritedWidget {
  const DashboardSlots({
    required super.child,
    this.vehicle,
    this.notice,
    this.care,
    this.missedRide,
    super.key,
  });

  final Widget? vehicle;
  final Widget? notice;
  final Widget? care;
  final Widget? missedRide;

  static DashboardSlots? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DashboardSlots>();

  @override
  bool updateShouldNotify(DashboardSlots oldWidget) =>
      vehicle != oldWidget.vehicle ||
      notice != oldWidget.notice ||
      care != oldWidget.care ||
      missedRide != oldWidget.missedRide;
}
