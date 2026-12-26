import 'package:flutter/widgets.dart';

import '../../features/dashboard/presentation/views/widgets/widgets_exports.dart';
import '../../features/onboarding/presentation/views/widgets/launch/widgets_exports.dart';
import 'care_summary_slot.dart';
import 'listener_access_slot.dart';
import 'missed_ride_slot.dart';
import 'navigation_slot.dart';
import 'vehicle_status_slot.dart';

class DashboardComposition extends StatelessWidget {
  const DashboardComposition({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DashboardSlots(
    vehicle: const LaunchVehicle(turns: 0),
    notice: const ListenerAccessSlot(),
    care: const CareSummarySlot(),
    missedRide: const MissedRideSlot(),
    navigation: const NavigationSlot(),
    vehicleStatus: const VehicleStatusSlot(),
    child: child,
  );
}
