---
type: subsystem
summary: Kotlin side: process-wide Flutter engine, platform channels, notification listener, call control, foreground search service, boot receiver.
entry_points:
  - android/app/src/main/kotlin/com/aayushpandey/saddle/PlatformChannels.kt
  - android/app/src/main/kotlin/com/aayushpandey/saddle/SaddleEngine.kt
  - android/app/src/main/kotlin/com/aayushpandey/saddle/VehicleSessionService.kt
  - android/app/src/main/kotlin/com/aayushpandey/saddle/RideNotificationListener.kt
  - android/app/src/main/kotlin/com/aayushpandey/saddle/CallControl.kt
  - android/app/src/main/AndroidManifest.xml
covers:
  - android/app/src/main/**
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: ios-native type: mirrors reason: Same channel names and Dart contracts implemented on both platforms
---

- One Flutter engine per process (SaddleEngine) so the Dart link survives swipe-away and can start headless from BootReceiver. MainActivity is a thin host. PlatformChannels registers everything on the engine, not the activity. Manifest declares FOREGROUND_SERVICE_LOCATION and SEND_SMS 'ride check-in' with no matching feature. The session file map listing Template.kt and SceneDelegate under android/ios is stale. <!-- id:ee7e -->
- Channels: saddle/bluetooth, saddle/phone, saddle/notifications (event), saddle/now_playing (event), saddle/ride_assist, saddle/vehicle_search. Notification listener relays Google Maps and CATEGORY_CALL notifications and starts NowPlayingWatcher. Stop action on the foreground notification goes through VehicleSearchReceiver. <!-- id:e0f8 -->
