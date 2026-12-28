---
type: subsystem
summary: drift SQLite (saddle.db, schema 6) for rides, samples, turns, route, fills, care items, garage, odometer marks; prefs and Hive for the rest.
entry_points:
  - lib/core/storage/database/app_database.dart
  - lib/core/storage/database/tables/
  - lib/core/storage/database/database_module.dart
  - lib/core/storage/storage_module.dart
  - docs/adr/0006-sql-store.md
covers:
  - lib/core/storage/**
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: backup type: related_to reason: Schema changes must update snapshot table lists
---

- schemaVersion 6. Migration history: v2 ble_name, v3 vehicle profile columns, v4 samples lat/lon, v5 gps_m, route_points, stops, v6 fuel anchor, unconnected, missed_rides, odometer_marks. Add a table to @DriftDatabase, export it, bump version, add an onUpgrade step, then add it to both backup snapshot lists. ADR 0006 lists 7 tables, the code has 11. <!-- id:be69 -->
- Hardening: AppDatabase wraps onUpgrade in transaction(), guards downgrades (from > to throws StateError), sets PRAGMA busy_timeout = 5000, and DatabaseModule registers dispose: closeAppDatabase. EncryptedHiveStore uses openLazyBox, rejects reserved __format__ on read/write/delete, destroys dataKey on open failure, and recovers from corrupt boxes and permanent keystore errors. SharedPreferencesStore serialises writes with AsyncLock and attempts all keys in removeByPrefix. <!-- id:db02 -->
