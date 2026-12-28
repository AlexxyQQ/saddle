---
type: subsystem
summary: Best-effort crash detection (100 Hz native accelerometer + Dart detector), 60 s full-screen countdown with relaunch persistence, Android SMS / iOS message compose, and manual emergency call buttons; plus LanguageTile for LocaleCubit.
entry_points:
  - lib/features/crash_alert/data/services/sensor_crash_alert_service.dart
  - lib/features/crash_alert/domain/helpers/crash_detector.dart
  - lib/features/crash_alert/domain/helpers/crash_arming.dart
  - lib/features/crash_alert/presentation/notifiers/crash_alert_notifier.dart
  - lib/features/crash_alert/presentation/views/widgets/crash_alert_overlay.dart
  - lib/features/crash_alert/presentation/views/widgets/crash_alert_card.dart
  - lib/features/app_settings/presentation/views/widgets/language_tile.dart
covers:
  - lib/features/crash_alert/**
  - lib/features/app_settings/presentation/views/widgets/language_tile.dart
  - lib/features/app_settings/presentation/enums/language_choice.dart
  - android/app/src/main/kotlin/com/aayushpandey/saddle/CrashAlertChannel.kt
  - android/app/src/main/kotlin/com/aayushpandey/saddle/CrashAlertReceiver.kt
  - android/app/src/main/kotlin/com/aayushpandey/saddle/CrashSensor.kt
  - docs/adr/0018-crash-alert-and-language-picker.md
edges:
  - to: vehicle-link type: depends_on reason: Reads IVehicleLink status and telemetry speedKmh for arming and pre/post-impact speed.
  - to: android-native type: depends_on reason: CrashSensor (100 Hz), CrashAlertChannel (full-screen alarm notification, wake lock, SmsManager), CrashAlertReceiver (I am OK action).
  - to: ios-native type: depends_on reason: CrashAlertChannel in AppDelegate.swift (CMMotionManager 100 Hz, UNUserNotificationCenter, MFMessageComposeViewController).
  - to: app-shell type: related_to reason: Mounted in app/app.dart (CrashAlertOverlay), app/bootstrap.dart (CrashAlertNotifier), and app/composition/app_rows_slot.dart (LanguageTile + CrashAlertSlot).
---

- Detection pipeline (ADR 0018): CrashArming enables native 100 Hz sampling only when crash alert is on AND moving >= 10 km/h (with 30 s grace window) or connected with unknown speed. Native CrashSensor / CMMotionManager never stream raw samples — only impact bursts (>= 3.0 g over 300 ms, 1 s gap) and 1 Hz acceleration deviationG. CrashDetector requires >= 5.0 g (or >= 8.0 g without speed confirmation), pre-impact speed >= 10 km/h when known, 3 s settle window (10 s give-up), and either post-impact speed <= 5 km/h (rejecting >= 12 km/h potholes) or >= 2 still motion windows (<= 0.08 g) after an >= 8.0 g impact if BT and GPS are both lost. <!-- id:ca01 -->
- Storage & countdown: Off by default in IPreferencesStore (`crash_alert.enabled`), requiring CrashExplainDialog confirmation. Up to 5 contacts (7-15 digits, optional leading `+`; read-modify-write serialised via AsyncLock in CrashAlertRepositoryImpl) and active 60 s CrashCountdown live in EncryptedHiveStore (`crash_alert_contacts`, `crash_alert_countdown`), outside SessionScope. SensorCrashAlertService guards `_begin`/`confirmOk`/`_expire`/`_restore`/`dispose` with generation + `_starting` checks, awaits initial settings before `_restore()`, keeps expired real-crash countdowns persisted if `_texts == null`, and clears `_lastFix` on disarm. `publishTexts` skips re-showing the notification when texts are unchanged so app resume does not re-trigger the alarm. <!-- id:ca02 -->
- Delivery & safety limits: Android sends silent SMS via SmsManager with Google Maps + OSM links (`CrashMapLink.both`) and per-contact status (`sent`, `permissionDenied`, `noSim`, `noService`, `failed`); iOS presents `MFMessageComposeViewController`. Neither platform ever auto-dials emergency numbers; `CrashResultView` only offers manual `tel:` buttons. Test mode runs the full 60 s countdown with a test badge and messages/calls nobody. `DeviceCrashPositionDataSource` selects `AppleSettings` on iOS and `AndroidSettings` on Android. <!-- id:ca03 -->
- Language picker: `LanguageTile` + `LanguageChoice` wrap `LocaleCubit` with System / English (`en-GB`) / Nepali (`ne-NP`) chips. `test/unit/config/translations_test.dart` enforces key parity, placeholder parity, and non-empty values between `en-GB.json` and `ne-NP.json`. <!-- id:ca04 -->
