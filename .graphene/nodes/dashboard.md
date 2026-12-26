---
type: subsystem
summary: Home tab: connection, speed, fuel gauge, range hero, mileage, parked spot, navigation and weather cards; tab shell; slots for cross-feature cards.
entry_points:
  - lib/features/dashboard/presentation/views/screens/dashboard_screen.dart
  - lib/features/dashboard/presentation/views/widgets/dashboard_cards.dart
  - lib/features/dashboard/presentation/views/widgets/dashboard_slots.dart
  - lib/features/dashboard/presentation/bloc/dashboard_bloc.dart
  - lib/features/dashboard/presentation/bloc/dashboard_state.dart
  - lib/app/composition/dashboard_composition.dart
covers:
  - lib/features/dashboard/**
  - lib/app/composition/dashboard_composition.dart
  - lib/app/composition/*_slot.dart
  - lib/app/composition/*_card.dart
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: vehicle-link type: depends_on reason: Telemetry, link status, connect toggle
  - to: range-estimation type: depends_on reason: Range hero uses RangeEstimator
  - to: app-shell type: depends_on reason: Care, missed-ride, notice, navigation and vehicleStatus cards come through DashboardSlots
  - to: navigation type: related_to reason: Entry card is the dashboard 'navigation' slot, composed in app/composition.
  - to: vehicle-status type: related_to reason: Entry card is the dashboard 'vehicleStatus' slot, composed in app/composition.
---

- Cross-feature cards use DashboardSlots (vehicle, notice, care, missedRide, navigation, vehicleStatus), filled by app/composition so dashboard never imports other features. Cards are laid out two per row (dashboard_cards.dart:56). Tabs are ride, analytics, care in an IndexedStack with zero transition (ADR 0011). Parking is recorded when the link drops. Telemetry shown: speed, odometer, fuel bars, range, mileage; trip meter is not shown. <!-- id:3a2c -->
