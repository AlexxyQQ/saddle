---
type: subsystem
summary: Local file backup/restore/export with auto backup, and optional Google Drive backup, both from one JSON dump of the drift tables.
entry_points:
  - lib/features/vehicle_settings/data/data_sources/local/local_backup_snapshot.dart
  - lib/features/vehicle_settings/data/data_sources/local/drive_backup_snapshot.dart
  - lib/features/vehicle_settings/data/repositories/local_backup_repository_impl.dart
  - lib/features/vehicle_settings/data/repositories/drive_backup_repository_impl.dart
  - lib/features/vehicle_settings/presentation/bloc/local_backup_cubit.dart
covers:
  - lib/features/vehicle_settings/data/data_sources/local/*backup*
  - lib/features/vehicle_settings/data/data_sources/remote/drive_*
  - lib/features/vehicle_settings/data/data_sources/remote/google_drive_auth_data_source.dart
  - lib/features/vehicle_settings/data/repositories/*backup*
  - lib/features/vehicle_settings/data/services/*auto_backup*
  - docs/GOOGLE_DRIVE.md
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: database type: depends_on reason: Snapshots list every drift table by hand
  - to: garage-vehicle-settings type: related_to reason: Backup cards render under the Display settings screen
  - to: database type: related_to reason: Schema changes must update snapshot table lists
---

- Local and Drive snapshots are JSON dumps of all 11 drift tables plus selected preferences, tagged with schema version; oldestRestorableSchema is 5 in both. Each snapshot class lists tables by hand (local_backup_snapshot.dart:47-58, drive_backup_snapshot.dart:24), so a new table must be added to both or it is silently not backed up. Drive needs your own OAuth client IDs and is optional. <!-- id:2028 -->
