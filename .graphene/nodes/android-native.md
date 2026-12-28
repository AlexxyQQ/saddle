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

- One Flutter engine per process (SaddleEngine) so the Dart link survives swipe-away and can start headless from BootReceiver (exported="false"). MainActivity is a thin host. PlatformChannels registers everything on the engine, not the activity. SaddleEngine.release() stops CrashAlertChannel and calls PlatformChannels.shutdown() (which guards worker.execute against shutdown). <!-- id:ee7e -->
- Channels: saddle/bluetooth, saddle/phone, saddle/notifications (event), saddle/now_playing (event), saddle/ride_assist, saddle/vehicle_search, saddle/crash_alert. RideNotificationListener caches smsPackages() for 60 s. CrashSensor synchronises window/burst state under a lock and zeroes burstPeak on stop(). CrashAlertChannel.sendSms uses idempotent finish() (cancelling its 30 s timeout and unregistering the receiver once). android/app/build.gradle.kts fails closed on release builds missing android/key.properties unless -Pallow-debug-signing=true is passed. <!-- id:e0f8 -->
