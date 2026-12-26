import 'package:flutter/widgets.dart';

import '../../features/vehicle_settings/presentation/views/widgets/widgets_exports.dart';
import 'app_rows_slot.dart';
import 'caller_sharing_slot.dart';
import 'cluster_control_slot.dart';
import 'vehicle_search_slot.dart';

class VehicleSettingsComposition extends StatelessWidget {
  const VehicleSettingsComposition({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => VehicleSettingsSlots(
    connection: const VehicleSearchSlot(),
    callerSharing: const CallerSharingSlot(),
    clusterControl: const ClusterControlSlot(),
    appRows: const AppRowsSlot(),
    child: child,
  );
}
