import 'package:flutter/widgets.dart';

class VehicleSettingsSlots extends InheritedWidget {
  const VehicleSettingsSlots({
    required super.child,
    this.connection,
    this.callerSharing,
    this.clusterControl,
    this.appRows,
    super.key,
  });

  final Widget? connection;
  final Widget? callerSharing;
  final Widget? clusterControl;
  final Widget? appRows;

  static VehicleSettingsSlots? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VehicleSettingsSlots>();

  @override
  bool updateShouldNotify(VehicleSettingsSlots oldWidget) =>
      connection != oldWidget.connection ||
      callerSharing != oldWidget.callerSharing ||
      clusterControl != oldWidget.clusterControl ||
      appRows != oldWidget.appRows;
}
