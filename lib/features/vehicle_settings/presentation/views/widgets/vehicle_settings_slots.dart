import 'package:flutter/widgets.dart';

class VehicleSettingsSlots extends InheritedWidget {
  const VehicleSettingsSlots({
    required super.child,
    this.connection,
    this.callerSharing,
    super.key,
  });

  final Widget? connection;
  final Widget? callerSharing;

  static VehicleSettingsSlots? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VehicleSettingsSlots>();

  @override
  bool updateShouldNotify(VehicleSettingsSlots oldWidget) =>
      connection != oldWidget.connection ||
      callerSharing != oldWidget.callerSharing;
}
