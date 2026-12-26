# 0018. Crash alert and language picker

Saddle adds a best-effort crash alert that watches phone motion while riding,
runs a 60-second countdown, and notifies emergency contacts, plus an in-app
language picker for English and Nepali. No scooter or physical phone was
available during development, so sensor thresholds, lock-screen wake, SMS
delivery, and iOS background behaviour have not been tested on hardware.

## Crash detection and thresholds

Detection is split across a thin native sampler and a pure-Dart state machine
(`CrashDetector`) so thresholds and edge cases are deterministic and unit-tested
without devices.

- **Arming (`CrashArming`)**: accelerometer sampling is off unless crash alert
  is enabled AND either the rider is moving at `>= 10 km/h`, within a `30 s`
  grace window after moving, or connected to the scooter with no speed reading
  yet. Disconnecting while parked or turning crash alert off immediately stops
  native sampling and cancels the GPS stream.
- **Native batching (`CrashSensor.kt` / `CrashAlertChannel` in Swift)**: samples
  the raw accelerometer at ~100 Hz (`10 ms` period) on a dedicated background
  thread/queue. Raw samples never cross the platform channel; native only emits:
  - `impact`: a burst whose peak total acceleration reaches `>= 3.0 g`,
    collected over `300 ms` with a `1000 ms` refractory gap.
  - `motion`: once per `1000 ms`, the standard deviation of total acceleration
    magnitude (`deviationG`) for stillness detection.
- **Speed selection (`CrashSpeedPicker`)**: prefers scooter BLE telemetry speed
  when at most `3 s` old, falling back to GPS speed when at most `3 s` old.
- **Decision rules (`CrashDetector`)**:
  - Ignores impacts below `5.0 g` (`impactG`).
  - Checks peak speed in the `5 s` before impact (`preImpactMs`): if known and
    `< 10 km/h` (`ridingKmh`), immediately rejects as `notRiding` (covers
    dropping the phone while parked).
  - Hard braking produces deceleration well below `5.0 g`, so it never arms an
    impact watch.
  - Waits at least `3 s` (`settleMs`) after impact and up to `10 s` (`giveUpMs`)
    before declaring `inconclusive`.
  - With fresh post-impact speed (`<= 3 s` old): if speed reaches `>= 12 km/h`
    (`resumedKmh`), rejects as `keptMoving` (covers potholes). If every sample
    in the last `3 s` is `<= 5 km/h` (`stoppedKmh`) and either pre-impact speed
    was riding or peak impact was `>= 8.0 g` (`strongImpactG`), confirms
    `crash`.
  - If Bluetooth drops at impact and GPS speed is also unavailable, confirms
    `crash` only when peak impact was `>= 8.0 g` and at least 2 post-impact
    motion windows in the last `3 s` have `deviationG <= 0.08 g`
    (`stillDeviationG`).

## Countdown, persistence, and test mode

- Triggering a crash (or tapping **Test the alert**) starts a `60 s`
  `CrashCountdown` persisted in `EncryptedHiveStore` under
  `crash_alert_countdown` alongside the last known `CrashPosition`.
- `CrashAlertOverlay` wraps the app above navigation and displays
  `CrashCountdownView` with a large **I am OK** button, progress ring, haptic
  and alert sound ticks, and live-region semantics.
- On relaunch, `SensorCrashAlertService._restore()` checks `takeOkPressed()`
  first, cancels if the user tapped **I am OK** on the Android notification
  while away, resumes the remaining countdown if still active, or runs expiry
  immediately if the deadline elapsed while the app was closed.
- Test mode runs the full `60 s` countdown and UI with a visible test badge,
  then finishes without sending SMS, opening the composer, or showing call
  buttons.

## Platform differences and background limits

| Capability | Android | iOS |
|---|---|---|
| Accelerometer | `Sensor.TYPE_ACCELEROMETER` via `CrashSensor` (no runtime permission) | `CMMotionManager` raw accelerometer (no `NSMotionUsageDescription` needed) |
| Background survival | Relies on `VehicleSessionService` foreground service (background vehicle search) plus a `90 s` partial `WAKE_LOCK` during countdown | Only while iOS keeps Saddle alive (e.g. active Bluetooth/location); iOS can suspend the app at any time |
| Countdown alert | High-importance `CATEGORY_ALARM` notification with countdown chronometer, **I am OK** broadcast action (`CrashAlertReceiver`), and `USE_FULL_SCREEN_INTENT` + `MainActivity` `setShowWhenLocked`/`setTurnScreenOn` | Two `UNUserNotificationCenter` local notifications (immediate alert and countdown-end reminder); cannot wake or draw over the lock screen |
| Contact messaging | Silent `SmsManager` (`SEND_SMS` permission) with per-contact `BroadcastReceiver` result (`sent`, `permissionDenied`, `noSim`, `noService`, `failed`) and `30 s` timeout | Presents `MFMessageComposeViewController` pre-filled with recipients and message body; rider must tap Send because iOS prohibits silent SMS |
| Location links | Both Google Maps and OpenStreetMap URLs rounded to 5 decimals (`CrashMapLink.both`), or localized fallback text when unavailable | Same |
| Emergency calling | Never auto-dials; `CrashResultView` offers manual `tel:` dialer buttons for saved contacts and Nepal emergency numbers | Same |

## Consent and emergency contact storage

- Crash alert defaults to **off** (`IPreferencesStore` key
  `crash_alert.enabled`). Enabling it requires confirming `CrashExplainDialog`,
  which states that detection is best-effort, can miss crashes or raise false
  alarms, explains Android vs iOS background and messaging limits, and states
  that Saddle never auto-dials emergency services.
- Up to 5 contacts are validated and normalised (`ContactNumber`: 7–15 digits
  with optional leading `+`) and stored encrypted in `EncryptedHiveStore` under
  `crash_alert_contacts`. Keys intentionally omit `SessionScope.keyPrefix` so
  emergency contacts stay configured locally across sessions, and Android
  `allowBackup="false"` keeps them off cloud backups.

## Language picker

- `LanguageTile` (in `lib/features/app_settings/`) surfaces the existing
  `LocaleCubit` in Settings with three `LanguageChoice` chips: Phone language
  (clears saved tag to `''` and follows platform locale), English (`en-GB`),
  and नेपाली (`ne-NP`).
- `test/unit/config/translations_test.dart` enforces key-set parity, matching
  `{placeholder}` tokens, and non-empty values between `en-GB.json` and
  `ne-NP.json`.

## Known gaps and left out

- Hardware calibration of `impactG`, `strongImpactG`, and `stillDeviationG` on
  real scooters and phone mounts.
- iOS `UNNotificationAction` for **I am OK** (tapping the notification opens
  the full-screen overlay instead).
- Contact-picker integration from the phone address book (manual entry only for
  now) and automatic emergency-services calling (intentionally excluded).
