---
type: subsystem
summary: Live vehicle status screen: live readings, health/warnings, tyres (310s), trips, track laps and per-bike personal bests, surfaced from a dashboard card slot.
entry_points:
  - lib/features/vehicle_status/presentation/views/screens/vehicle_status_screen.dart
  - lib/features/vehicle_status/presentation/bloc/vehicle_status_bloc.dart
  - lib/features/vehicle_status/data/repositories/vehicle_status_repository_impl.dart
  - lib/features/vehicle_status/domain/helpers/status_session.dart
  - lib/features/vehicle_status/domain/helpers/lap_tracker.dart
  - lib/app/composition/vehicle_status_slot.dart
covers:
  - lib/features/vehicle_status/**
  - lib/app/composition/vehicle_status_slot.dart
  - test/unit/features/vehicle_status/**
  - test/widget/features/vehicle_status/**
edges:
  - to: vehicle-link type: depends_on reason: Reads VehicleTelemetry, VehicleLinkStatus and VehicleModel from IVehicleLink and IGarageStore.
  - to: dashboard type: related_to reason: Entry card is the dashboard 'vehicleStatus' slot, composed in app/composition.
  - to: app-shell type: related_to reason: Route '/vehicle-status' is registered in AppRouter.
---

- Section visibility is capability- and data-driven (`VehicleStatus`): null readings are hidden; EV models (`!model.reportsStatus`) show `StatusView.unsupported`; SmartXonnect omits `intakeTemp` (raw/unverified offset); tyres require `capabilities.tyrePressure` (Apache RR310/RTR310); track requires Apache or Ntorq SmartXonnect/N251, with session lap list gated on `capabilities.lapTimer`. Ride modes render as `Mode N` because model-specific names are not confirmed on hardware (ADR 0016). <!-- id:vs01 -->
- Session state (`StatusSession` + `LapTracker`) tracks max lean angle and deduplicated lap records in memory, resetting on manual reset (`VehicleStatusSessionReset`) or reconnect (`disconnected` -> non-disconnected). Personal bests (`TrackRecords`: best lap, best 0–60, top speed) persist per vehicle address in `IPreferencesStore` under `vehicleStatus.records.<address>` and survive session resets. <!-- id:vs02 -->
- Presentation splits updates with `BlocSelector`: the screen shell only rebuilds on `(load, view, errorText)` and `canResetSession`, while `LiveSection`, `HealthSection`, `TyresSection`, `TripsSection` and `TrackSection` each select their own slice. Warnings use `liveRegion: true` with icon + spoken prefix; live metric tiles are not live regions so 1–10 Hz telemetry never spams screen readers. <!-- id:vs03 -->
