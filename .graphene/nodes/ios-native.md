---
type: subsystem
summary: Swift side: app-owned engine, CallKit, now playing, CoreBluetooth restoration for search, ANCS sharing, phone status.
entry_points:
  - ios/Runner/AppDelegate.swift
  - ios/Runner/Info.plist
covers:
  - ios/Runner/**
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: android-native type: mirrors reason: Same channel names and Dart contracts implemented on both platforms
---

- All Swift is in ios/Runner/AppDelegate.swift: AppDelegate with app-owned engine (GeneratedPluginRegistrant.register runs synchronously in didFinishLaunchingWithOptions so AwesomeNotifications receives didFinishLaunchingNotification — do not move it out or overwrite UNUserNotificationCenter.delegate), SceneDelegate, PhoneStatusChannel, PhoneCallMonitor (CallKit), NowPlayingMonitor (3 s poll, Music app only), LinkedVehicleDisplays, VehicleSearchCentral, NotificationSharingCentral (ANCS), and CrashAlertChannel (sensor reset on sensor queue, percent-encoded sms: fallback). Info.plist declares ITSAppUsesNonExemptEncryption=false, LSApplicationQueriesSchemes (sms), and background modes bluetooth-central/location/remote-notification; no aps-environment entitlement is shipped (unsigned sideload IPA). Podfile appends PERMISSION_* macros with set union. <!-- id:35a2 -->
