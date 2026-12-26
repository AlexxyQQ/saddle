---
type: subsystem
summary: Garage of bikes with profiles, model picker, and the Display settings screen (text, overspeed, ride-assist toggles, slots).
entry_points:
  - lib/features/vehicle_settings/presentation/views/widgets/vehicle_settings_form.dart
  - lib/features/vehicle_settings/presentation/bloc/vehicle_settings_bloc.dart
  - lib/features/vehicle_settings/presentation/views/widgets/vehicle_settings_slots.dart
  - lib/features/vehicle_settings/presentation/bloc/garage_bloc.dart
  - lib/core/services/vehicle/data/drift_garage_store.dart
covers:
  - lib/features/vehicle_settings/presentation/**
  - lib/features/vehicle_settings/domain/**
  - lib/features/vehicle_settings/data/repositories/garage_repository_impl.dart
  - lib/features/vehicle_settings/data/repositories/vehicle_settings_repository_impl.dart
  - lib/core/services/vehicle/data/drift_garage_store.dart
  - lib/core/services/vehicle/data/models/vehicle_display_settings_model.dart
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: database type: depends_on reason: bikes table through DriftGarageStore
  - to: display-text type: related_to reason: Edits the rider name, lines and pinned display
  - to: app-shell type: depends_on reason: Cross-feature rows come through VehicleSettingsSlots filled by app/composition
  - to: backup type: related_to reason: Backup cards render under the Display settings screen
---

- The display settings screen is composed in vehicle_settings_form.dart; cross-feature rows enter through VehicleSettingsSlots (connection, callerSharing, clusterControl, appRows) filled in app/composition/vehicle_settings_composition.dart. Adding a plain toggle means VehicleDisplaySettings, VehicleSettings, VehicleDisplaySettingsModel (toEntity/fromEntity), a bloc event and handler, state getter, and a VehicleToggleRow. Android-only rows (messageCounts, callButtons, rejectSms, rejectMessage) are gated by Theme.of(context).platform in vehicle_ride_assist_tile.dart. <!-- id:e947 -->
- The garage replaced the single paired scooter; IPairedVehicleStore reads and writes the selected bike and the selected address is in preference garage.selected. The legacy scooter.paired record is migrated into bikes on first load. The reported model code and software version are shown in settings and the code is saved to bikes.display_code. <!-- id:1009 -->
- ClusterControlSlot provides ClusterControlCubit -> VehicleClusterControl for FindVehicleButton (status byte 17 on Jupiter/Zest/U812) and VehicleBrightnessTile (experimental 5A F1 brightness, requiring explicit auto turn-signal cut-off selection first and never auto-sent on connect). VehicleMusicTile toggles opt-in nativeMusic (default false, 0x63 conflict handled by MusicScreenRules). <!-- id:c401 -->
