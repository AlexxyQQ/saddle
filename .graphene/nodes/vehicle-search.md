---
type: subsystem
summary: Background auto-reconnect: Dart keeper decides, Android foreground service or iOS pending connect keeps alive.
entry_points:
  - lib/features/vehicle_search/data/services/link_vehicle_search_keeper.dart
  - lib/features/vehicle_search/presentation/notifiers/vehicle_search_notifier.dart
  - lib/features/vehicle_search/data/data_sources/remote/channel_vehicle_search_data_source.dart
  - docs/adr/0010-background-vehicle-search.md
covers:
  - lib/features/vehicle_search/**
  - lib/app/composition/vehicle_search_slot.dart
  - lib/app/composition/vehicle_search_access.dart
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: vehicle-link type: depends_on reason: Keeper calls connect and redialNow
  - to: android-native type: depends_on reason: VehicleSessionService foreground service and BootReceiver
  - to: ios-native type: depends_on reason: VehicleSearchCentral pending connect and state restoration
---

- Dart decides, native keeps alive. Setting key is vehicle.search.enabled (default on). The keeper calls connect and retries every 30 s when the adapter refuses; a deliberate disconnect pauses search. Android scans LOW_POWER filtered to the paired address and tells Dart 'nearby'; iOS keeps a pending CBCentralManager connect with a restore identifier. Force-quit on iOS and force-stop on Android end it until the app is opened. <!-- id:0f39 -->
