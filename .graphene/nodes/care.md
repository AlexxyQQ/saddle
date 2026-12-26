---
type: subsystem
summary: Service log, intervals and guide, fuel fills, insurance/PUC dates, refuel and low-fuel alerts, due reminders.
entry_points:
  - lib/features/care/data/services/vehicle_care_monitor.dart
  - lib/features/care/domain/helpers/care_math.dart
  - lib/features/care/domain/helpers/refuel_detector.dart
  - lib/features/care/domain/helpers/low_fuel_watch.dart
  - lib/features/care/presentation/notifiers/care_alert_notifier.dart
  - lib/features/care/presentation/routes/care_routes.dart
covers:
  - lib/features/care/**
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: vehicle-link type: depends_on reason: Care monitor watches telemetry and flashes text on line one
  - to: database type: depends_on reason: fills, items, readings, bikes
  - to: range-estimation type: related_to reason: Fill log writes learned km/l and the fuel anchor
---

- Alerts are refuel (gauge rise), lowFuel (range at or under threshold 10-60 km, default 25, or empty gauge) and due (services). They go out as local notifications and flash on line one for 10 s. Refuels, mileage and fuel card are hidden for EVs. The reference slice for new features per RULES.md. Care writes learned km/l and the fuel anchor after each fill change. <!-- id:a9dd -->
