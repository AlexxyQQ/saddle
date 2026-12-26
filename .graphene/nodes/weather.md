---
type: subsystem
summary: Open-Meteo weather, air quality and place name pushed to the cluster every 15 minutes and shown on the dashboard.
entry_points:
  - lib/features/weather/data/services/vehicle_weather_sync.dart
  - lib/features/weather/data/data_sources/remote/open_meteo_weather_data_source.dart
  - lib/core/services/vehicle/data/helpers/weather_frames.dart
covers:
  - lib/features/weather/**
  - lib/core/services/vehicle/data/helpers/weather_frames.dart
  - lib/core/services/vehicle/domain/enums/weather_kind.dart
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: vehicle-link type: depends_on reason: Sends weather, location and screen frames via IVehicleReadyTask
  - to: display-text type: related_to reason: Writes ambient conditions that feed {temp}, {weather}, {aqi}, {place} tokens
---

- Open-Meteo forecast and air quality, no key, refreshed every 15 minutes, and sent only for models whose capabilities allow it (weather: Jupiter family, Raider, Ntorq U577 Premium; place: all but iQube). Switches the cluster to the weather screen (0x78) and restores home when navigation starts. Weather frames are skipped while a call is on screen. <!-- id:6b1f -->
