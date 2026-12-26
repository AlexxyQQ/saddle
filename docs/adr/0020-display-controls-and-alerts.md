# 0020. Display controls, native music, message alerts and ANCS handoff

ADR 0016 added protocol encoders and capability flags for cluster controls,
native music frames, social counters, SMS sender frames and ANCS handoff without
wiring them into user-facing flows. This ADR records how Saddle exposes each
feature safely on Android and iOS, and what was deliberately left out.

## Decision

### 1. Cluster controls (Find my vehicle and experimental brightness)

- **Find my vehicle** is shown only for models with `capabilities.findMe`
  (Jupiter U279/U566/U745, Zest U714 and Ntorq U812). Tapping it flags status
  byte 17 for up to 10 status frames while connected.
- **Cluster brightness (`5A F1`)** changes persistent vehicle state, and byte 6
  writes the auto turn-signal cut-off setting in the same frame. Because Saddle
  cannot read the cluster's current cut-off setting, `VehicleClusterControl`
  refuses brightness writes until the rider explicitly selects auto turn-signal
  cut-off on or off in `VehicleBrightnessTile`. Brightness is never sent
  automatically on connect.

### 2. Native cluster music screen

- Controlled by `VehicleDisplaySettings.nativeMusic`, defaulting to `false` so
  existing scrolling text behaviour is unchanged unless opted in.
- Supported models use `MusicLayout.standard` (Jupiter U279/U566/U745) or
  `MusicLayout.timed` (Ntorq U577 Premium, Apache RR 310, RTR 310, N597).
- **`0x63` frame conflict (`MusicScreenRules`)**: `5B 63` is both the cluster's
  line-two text frame and the artist frame on Jupiter/Ntorq/N597.
  - Apache RR 310 and RTR 310 never send `5B 63` as artist; Apache RTR 310
    (U400) sends `5B 61` for album when available.
  - On Jupiter/Ntorq/N597, `5B 63` carries artist only while a track is playing
    and `pinnedDisplay` is `off` or `music`. Any other pinned metric keeps line
    two.
- **Metadata sources**: Android's `NowPlayingWatcher` reports `album`,
  `positionMs`, `durationMs` (from `MediaController` metadata/playback state)
  and `volumePercent` (from `AudioManager` `STREAM_MUSIC`). iOS's
  `NowPlayingMonitor` reports Apple Music `album`, `positionMs`, `durationMs`
  (from `MPMusicPlayerController.systemMusicPlayer`) and `volumePercent` (from
  `AVAudioSession.sharedInstance().outputVolume`).
- **Handlebar media buttons (`5A 6B`) skipped**: In the Android protocol
  analysis, `5A 6B` lists only partial values (`232 play, 233 pause, 238 …`)
  without observed byte offsets, complete next/previous mappings, or per-model
  verification. Saddle keeps `5A 6B` for model detection only and does not bind
  transport commands.

### 3. Android message counts and SMS sender

- Controlled by `VehicleDisplaySettings.messageCounts`, defaulting to `false`
  and hidden on iOS (iOS exposes no active notification list or SMS receiver to
  apps).
- `RideNotificationListener` counts active non-call, non-ongoing,
  non-group-summary notifications for:
  - WhatsApp (`com.whatsapp`, `com.whatsapp.w4b`): chat count + message count
    via `EXTRA_MESSAGES` array length (falling back to 1).
  - Facebook / Messenger (`com.facebook.orca`, `com.facebook.katana`,
    `com.facebook.mlite`).
  - Instagram (`com.instagram.android`).
  - SMS apps: the device's default SMS package
    (`Telephony.Sms.getDefaultSmsPackage`) plus common stock SMS packages.
- **Privacy boundary**: Message text/body is never read, stored or logged. For
  incoming SMS notifications, only the sender title (`EXTRA_CONVERSATION_TITLE`
  or `EXTRA_TITLE`) is forwarded transiently and is excluded from the relay
  snapshot.
- **Display routing & priority**:
  - `IMessageCountsStore` feeds `PhoneStatus.unreadMessages` (gated by
    `messageCounts` and `capabilities.unreadCount` for SmartXonnect, Raider and
    Ronin), `SocialFrames` (`5B 9C` on new-stack models, zeroed once if the
    rider later turns the toggle off), and the `{whatsapp}` display template
    token.
  - `VehicleMessageSession` sends `SmsSenderFrames` (`5B 53`) via
    `IVehicleLink.sendHeldText` (with the observed 8x repeat burst) only when
    higher-priority screens are idle:
    **call (`ICallActivity.onScreen`) > navigation (`INavigationActivity.active`) > care flash (`ITextHold.held`) > SMS sender > music / text**.

### 4. iPhone caller names over ANCS (`VehicleCallerSharing`)

- When `callerSharing` is enabled, iOS reports `ancsAuthorized`, and the
  connected model has `capabilities.ancsControl` (`ntorqU577Base`,
  `ntorqU577Premium`), `VehicleCallerSharing` sends `ClusterControlFrames.ancs`
  (`5A F1` with `AncsCommand.normal` and the stored or default brightness level)
  once per connection.
- While a call is ringing (`VehicleCallState.ringing`) with sharing active,
  `VehicleCallerSharing` calls `IVehicleLink.pauseCycle(maxPause: 65s)` and
  resumes via `resumeCycle()` as soon as the call is answered, ends, or the
  link drops.
- **Model mapping for cycle pause** (from iOS spec section 3.1 method 2):

| iOS `BLEType` | Saddle `VehicleModel` | Sends `5A F1` ANCS | Pauses cycle while ringing |
|---|---|---|---|
| `U577` | `ntorqU577Base` | Yes | Yes |
| `U577_Premium` | `ntorqU577Premium` | Yes | Yes |
| `N251` | `ntorqSmartXonnect` | No | Yes |
| `U716` | `ntorqU716` | No | Yes |
| `N360` / `N360_IOT` | `raider` | No | Yes |
| `U408` | `jupiterU408` | No | Yes |
| `U399C` | `apacheRr310` | No | Yes |
| `U400` | `apacheRtr310` | No | Yes |
| `N597` | `apacheN597` | No | Yes |
| `U812` | `ntorqU812` | No | Yes |
| `U714` | `zestU714` | No | Yes |

- **Excluded from pause**: `N109` and `U816` do not exist in Saddle's
  `VehicleModel` enum; `ntorqN251`, `ntorqU458` and `ntorqU377` (ids 43–45) do
  not match any analysed vehicle id (ADR 0016); Jupiter U279/U566/U745/U532,
  Apache U449/U469/U796/U797, Ronin and iQube are not listed in iOS spec 3.1
  method 2.

### 5. Features left out

- **Voice-assistant handlebar button (`CallButton.voiceAssistant`, code 4)**:
  On Android 10–15, Background Activity Launch (BAL) restrictions block apps
  (including those running a foreground service) from calling `startActivity`
  with `Intent.ACTION_VOICE_COMMAND` or `Intent.ACTION_ASSIST` while the phone
  is locked or in the background without special system exemptions. iOS exposes
  no API to invoke Siri from a BLE callback. Code 4 remains ignored.
- **Handlebar accept/reject on iOS**: CallKit provides no API to answer or end
  carrier calls from a third-party app (ADR 0011). Call button and reject-SMS
  toggles stay hidden on iOS.

## Consequences

- Opt-in toggles (`nativeMusic`, `messageCounts`, `callerSharing`) and the
  cut-off-first brightness safeguard keep default cluster traffic conservative
  while letting riders test newly wired frames on hardware.
- Hardware verification is still needed for brightness writes, `5A F1` ANCS
  behaviour, `5B 9C` social counts, `5B 53` SMS sender, and `5B 60`–`63` native
  music rendering (ADR 0016).
