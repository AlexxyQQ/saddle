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

- All Swift is in ios/Runner/AppDelegate.swift (657 lines): AppDelegate with app-owned engine, SceneDelegate, PhoneStatusChannel, PhoneCallMonitor (CallKit), NowPlayingMonitor (3 s poll, Music app only), LinkedVehicleDisplays, VehicleSearchCentral, NotificationSharingCentral (ANCS). No channel for accept/end call, SMS or turn notifications exists on iOS. Background modes: bluetooth-central, location, remote-notification. <!-- id:35a2 -->
