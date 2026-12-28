---
type: subsystem
summary: BLE link to TVS SmartXonnect clusters: GATT setup, per-family frame encode/decode, telemetry merge, model detection, heartbeat.
entry_points:
  - lib/core/services/vehicle/data/reactive_ble_vehicle_link.dart
  - lib/core/services/vehicle/data/helpers/telemetry_frames.dart
  - lib/core/services/vehicle/data/helpers/status_frames.dart
  - lib/core/services/vehicle/data/helpers/navigation_frames.dart
  - lib/core/services/vehicle/data/helpers/cluster_control_frames.dart
  - docs/adr/0016-cluster-protocol-corrections-and-extras.md
covers:
  - lib/core/services/vehicle/**
last_commit: 6662399
edges:
  - to: onboarding-permission type: related_to reason: Pairing screen scans and connects to the cluster
---

- Protocol: 20-byte frames [start, did, payload, checksum/0, 0xFF]. Start 0x5B normal, 0x5A nav control and all inbound telemetry (telemetry_frames.dart:33). Per-model XOR via FrameCrypto (frame_crypto.dart:33-63). Sent opcodes: 0x4A status every 2 s, 0x52 rider, 0x4C line one, 0x63 line two, 0x43 caller, 0x4F nav text, 0x4E nav control, 0x5D weather, 0x5C place, 0x4C screen switch. Full table in the research file saddle-inventory.md section 3. <!-- id:dd4c -->
- FrameIds defines 0x9C social, 0x62 song, 0x63 artist, 0x65 artistRaider, 0x60 playState and 0x53 sms that are never sent. Music is shown as line-one text through MusicLine, not music frames. 0x63 is both line two and artist. The screen-switch frame reuses the line-one did 0x4C and is skipped on n360 because it would look like line one. <!-- id:0814 -->
- Telemetry fields parsed but never read anywhere: averageSpeedKmh, topSpeedKmh, serviceReminder, milCode, turnIndicators, engineLoad, intakeTemp, engineTemp, batteryVoltage, engineRunTime, gear, rideMode, leanAngle, lapNumber, tripA, tripB and all race* fields. VehicleTelemetry.hasHealth has no callers. Adding a field means VehicleTelemetry plus its merge() plus TelemetryFrames._merge. <!-- id:7238 -->
- 28 VehicleModel values in 7 families (ntorq, jupiter, smartXonnect, n360, apache, ronin, iqube). Model detection from inbound frames only recognises Ntorq SmartXonnect and U577 Premium (vehicle_model.dart:354). vehicleId, theme and hasTft are never read outside the enum; capabilities music, socialCounts, smsSender, birthday, gear, rideMode, leanAngle, lapTimer are unused, only fuel, weather, location and findMe are read. <!-- id:aef9 -->
- Cleanup calls are best effort and logged at debug (ADR 0007). Frames queued for one connection are dropped if the link reconnects. Write timeout 2 s (5 s on iOS); 3 failed status writes drop the attempt; setup 15 s, retry 1 s then 8 s. Android requests MTU per model, iOS never does. <!-- id:5d20 -->
- ADR 0016 (cluster protocol corrections). Arrow schemes: A raw Maneuver.mappls (Apache 310s, SmartXonnect/U408/U532, Raider TFT), C decimal table read as hex (Apache U796/U797/N597), Raider LCD table only when 5A 11 byte 9 == 0xE3 (VehicleModel.lcdClusterModelCode, passed as NavigationFrames.encode vehicleModelCode; the nav session must pass currentTelemetry.vehicleModelCode). AM=0/PM=1 everywhere. Apache cancel = 5A 4E + zeros, non-U449/U469 only. 5A 18 minus 40 except SmartXonnect-family intake (raw). New telemetry decoders: TelemetryFrames._extras (throttle/0-60/trip/tyre/lamps), WarningFrames, TyreFrames. Outbound helpers in data/helpers: MusicFrames, SocialFrames, SmsSenderFrames, ClusterControlFrames (5A F1, no checksum; day/night not shipped). Link: startFindMe (10 status frames), pauseCycle/resumeCycle (safety timer, skipped ticks do not count as failures), 400 ms best-effort disconnect frame. Nothing outbound except the disconnect frame is automatic. Trip B on Raider/U449, 310 battery unit, sensor fault bits and Raider music are deliberately not decoded (unobserved/disagreeing). <!-- id:7250 src:vehicle protocol work -->
- Link hardening: ready tasks bounded by readyTaskTimeout (30 s), phone status read bounded by phoneStatusTimeout (2 s), _onInbound wraps _processInbound in try/catch, _closeAttempt emits cleared rangeEstimate, reloadVehicle ignores another bike while connected and clears model when no bike is stored, _detect re-reads the bike from IGarageStore so renames survive. DriftGarageStore serialises ops through AsyncLock in _guard, preserves displayCode on upsert, and remove() deletes only the bikes row so historical rides/care stay intact. GarageDisplayCodeSync saves against IVehicleLink.currentAddress and clears its latch in finally. <!-- id:b402 -->
