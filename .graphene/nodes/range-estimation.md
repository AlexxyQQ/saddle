---
type: subsystem
summary: Remaining-range estimate per bike from a stored fuel anchor, gauge sanity band, fill-log mileage; EV from battery percent.
entry_points:
  - lib/core/services/vehicle/domain/range_estimator.dart
  - lib/core/services/vehicle/domain/ride_range_estimator.dart
  - docs/adr/0009-vehicle-profile-and-range.md
  - docs/adr/0012-fuel-gauge-codes.md
covers:
  - lib/core/services/vehicle/domain/range_estimator.dart
  - lib/core/services/vehicle/domain/ride_range_estimator.dart
  - lib/core/services/vehicle/domain/entities/vehicle_profile.dart
  - lib/core/services/vehicle/domain/entities/vehicle_specs.dart
  - lib/features/care/data/services/care_fuel_anchor_sync.dart
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: vehicle-link type: depends_on reason: Fed by telemetry frames, owned by the link across reconnects
  - to: care type: related_to reason: Fill log writes learned km/l and the fuel anchor
---

- Fuel range counts down from an anchor stored per bike (fuel_anchor_odo, fuel_anchor_litres): litres = anchorLitres - km since anchor / kmpl. The gauge is only a sanity band, a reading counts after holding 10 s, a rise of 2 bars or 15 points is a refuel. km/l priority is fuelLog, clusterEconomy, then profile. EVs use cluster range, else battery percent times full-charge range. <!-- id:df44 -->
- Default specs per series live in VehicleSpecs; a test fails if a VehicleModel has no specs. Drive restore accepts schema 5 and fills new columns with nothing. Fuel code above gauge size means empty, gauge size plus one means full (ADR 0012); the empty code is not confirmed on a real scooter. <!-- id:fcd8 -->
