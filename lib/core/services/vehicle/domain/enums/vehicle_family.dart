import 'vehicle_nav_layout.dart';

enum VehicleFamily {
  ntorq,
  jupiter,
  smartXonnect,
  n360,
  apache,
  ronin,
  iqube;

  bool get prefixedLineOne =>
      this == VehicleFamily.n360 || this == VehicleFamily.apache;

  VehicleNavLayout get navLayout => switch (this) {
    VehicleFamily.smartXonnect ||
    VehicleFamily.n360 => VehicleNavLayout.smartXonnect,
    VehicleFamily.apache => VehicleNavLayout.apache,
    VehicleFamily.ronin => VehicleNavLayout.ronin,
    VehicleFamily.ntorq ||
    VehicleFamily.jupiter ||
    VehicleFamily.iqube => VehicleNavLayout.standard,
  };
}
