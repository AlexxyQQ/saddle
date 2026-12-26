---
type: subsystem
summary: Phone calls, Google Maps turns and caller names mirrored to the cluster; handlebar call buttons and SMS reject (Android).
entry_points:
  - lib/features/ride_assist/data/services/vehicle_call_session.dart
  - lib/features/ride_assist/data/services/vehicle_navigation_session.dart
  - lib/features/ride_assist/data/services/vehicle_message_session.dart
  - lib/features/ride_assist/data/helpers/maps_notification_parser.dart
  - lib/features/ride_assist/data/data_sources/remote/channel_ride_assist_data_source.dart
  - lib/features/ride_assist/data/services/vehicle_caller_sharing.dart
  - lib/features/ride_assist/domain/usecases/start_ride_assist_use_case.dart
covers:
  - lib/features/ride_assist/**
  - lib/core/services/vehicle/data/helpers/navigation_frames.dart
  - lib/core/services/vehicle/data/helpers/call_frames.dart
  - lib/core/services/vehicle/domain/enums/maneuver.dart
  - lib/core/services/vehicle/domain/enums/call_button.dart
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: vehicle-link type: depends_on reason: Sends nav, caller, ANCS and SMS sender frames, reads switchStatus from telemetry
  - to: android-native type: depends_on reason: Maps, call, social count and SMS notifications, call control, SMS come from Kotlin channels
  - to: ios-native type: depends_on reason: CallKit state and ANCS request come from Swift
---

- Android-only pieces: handlebar accept/reject/reject-with-SMS (switchStatus low 6 bits, vehicle_call_session.dart:358-368), Maps turn parsing (notification text regexes plus icon bitmap match), reading call log, and active notification counts + SMS sender titles (RideNotificationListener/NotificationRelay -> VehicleMessageSession -> IMessageCountsStore / SmsSenderFrames). iOS has CallKit state only, with 'Unknown' caller, or optional ANCS mode (ADR 0011, 0015, 0020). Voice-assistant button code 4 is ignored due to Android 10-15 BAL restrictions and iOS limits. <!-- id:d2fe -->
- Call labels only improve in rank: contact name over number over fallback (CallFrames.rank). Caller frames repeat every 500 ms ringing and 1 s active, max 60 s ringing; outgoing calls have no timeout. Nav resend is 2.0 s or 2.2 s per layout with 400 or 100 ms frame gap. Four nav layouts: standard, smartXonnect, apache, ronin. Navigation passes vehicleModelCode for Raider LCD arrows and sends Apache cancel (5A 4E) once on stop. <!-- id:c9e2 -->
- INavigationSession has guide({step}) and endGuidance(). While guided, VehicleNavigationSession ignores Maps step, removed and ended notices (in-app navigation wins); endGuidance calls onEnded so the stopped step and display text go out like a Maps stop. The turns setting is shown on iOS too with turnsHintIos copy. Key 'saddle.guidance' is the pin key. <!-- id:ddc1 -->
- VehicleCallerSharing sends 5A F1 ANCS once per connection on models with capabilities.ancsControl (ntorqU577Base, ntorqU577Premium) when enabled and iOS-authorized, and pauses/resumes cyclic frames via pauseCycle/resumeCycle while ringing on the 11 mapped iOS ANCS models (ADR 0020). <!-- id:a401 -->
- VehicleMessageSession enforces display priority for SMS sender (5B 53 via sendHeldText + 8x repeats): call > navigation > care flash (ITextHold.held) > SMS sender > music/text. Message body is never read, stored or logged. <!-- id:a402 -->
