---
type: subsystem
summary: Ride recording, history, stats, replay maps, CSV export, and unconnected (missed) ride detection.
entry_points:
  - lib/features/analytics/data/services/vehicle_ride_recorder.dart
  - lib/features/analytics/data/services/vehicle_missed_ride_detector.dart
  - lib/features/analytics/domain/helpers/ride_math.dart
  - lib/features/analytics/presentation/routes/analytics_routes.dart
  - lib/features/analytics/presentation/views/widgets/ride_detail_body.dart
  - lib/features/analytics/presentation/views/widgets/analytics_stats_grid.dart
covers:
  - lib/features/analytics/**
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: vehicle-link type: depends_on reason: Recorder samples telemetry every 5 s; missed-ride detector compares odometer
  - to: database type: depends_on reason: rides, samples, turns, route_points, stops, missed_rides, odometer_marks
---

- Recorder samples every 5 s (RideMath.sampleMs), moving means 3 km/h or more, a ride ends after 10 minutes idle. Samples store speed, odo, trip, fuel bars, range, rpm, instant and average economy, nav distance left. Ride detail shows speed chart, speed, RPM and economy bands. README says replay runs 0.5x to 4x but the enum is 1x, 2x, 5x, 10x, 30x, 60x. <!-- id:00c8 -->
- A missed ride is an odometer rise of 1 km or more between connections, held 3 s; saved as one rides row with unconnected=true, no samples. It counts toward distance and ride count but is left out of speed averages and hour charts (ADR 0013). Map basemap is OpenFreeMap vector tiles with OSM raster fallback (ADR 0014); vector_tile is pinned to 4 by a dependency override. <!-- id:292a -->
- Basemap, tile source, vector/raster layers and attribution moved out of analytics to lib/core/services/map (domain, data, map_module) and lib/core/presentation/map (RideBasemapCubit, RideTileLayer, RideMapAttribution, models) for the navigation feature; class names are unchanged. IRidePlaceDataSource gained currentFix() (single fix with a 15 s limit) used by navigation. <!-- id:1387 -->
