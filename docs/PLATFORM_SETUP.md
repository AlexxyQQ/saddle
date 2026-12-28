# Platform setup: permissions, backups, network security

## Principle: declare only what the app uses

Every declared permission must be justified to Google Play and App Review, is visible to
users on the store listing, and widens what an attacker can do if the app is compromised.
Saddle declares only these, and `lib/features/permission/` knows only these:

| Permission | Why |
|---|---|
| Bluetooth (scan, connect) | Talk to the cluster. Scan is declared `neverForLocation` |
| Location (while using; Always on iOS) | Record ride routes and save the parked spot |
| Notifications | The background-search notice and low-fuel and service alerts |
| Phone state, answer calls, call log | Caller on the display, handlebar accept or reject, missed-call count (Android) |
| Contacts (read) | Show the caller's name instead of a number |
| SMS (send) | Reject-with-text replies and ride check-ins (Android) |
| Notification access | Read Maps and media notifications for directions and music (Android) |
| Battery-optimisation exemption | Keep the background search alive (Android) |
| Foreground service (connected device, location), boot completed | The background search service and its restart after a reboot (Android) |

Add a permission only with a feature that needs it, in the same change: manifest or
`Info.plist` entry, the matching `PERMISSION_*` macro in `ios/Podfile`, the
`AppPermission` value and a purpose string that says exactly why.

---

## Android — `android/app/src/main/AndroidManifest.xml`

Permissions are grouped under a *"Permission module — remove the ones your app doesn't
use"* comment. Removed on purpose:

| Removed | Why / alternative |
|---|---|
| `CALL_PHONE` | Use an `ACTION_DIAL` intent (`url_launcher` `tel:`) — needs no permission |
| Camera, microphone, photos and media, storage, calendar, activity recognition | Never used. Share the ride CSV through the system share sheet instead of storage access |
| `WRITE_CONTACTS` | Read-only; add back only if you write |
| `BLUETOOTH_ADVERTISE` | Only for apps acting as a BLE peripheral |
| `ACCESS_BACKGROUND_LOCATION` | Never declared; requires a Play Console declaration |

Plugins merge their own permissions at build time (e.g. `firebase_messaging` adds
`WAKE_LOCK`, `ACCESS_NETWORK_STATE`). Inspect the merged result in
`build/app/intermediates/merged_manifests/release/…/AndroidManifest.xml` and strip
anything unwanted with `tools:node="remove"`.

### Backups

`android:allowBackup="false"` plus `data_extraction_rules.xml` (API 31+) and
`backup_rules.xml` (API ≤ 30) excluding every domain. Tokens, preferences and log files
are never copied to Google Drive or device-to-device transfers. If you want backup of
specific non-sensitive data, enable it and `<include>` only those paths.

### Network security

`res/xml/network_security_config.xml` (main): HTTPS only, system CAs only. The **debug**
source set overrides it to allow cleartext to `10.0.2.2`/`localhost`/`127.0.0.1` and trust
user-installed CAs (for Charles/mitmproxy). Certificate pinning can be added with a
`<domain-config>` + `<pin-set>` (always include a backup pin and an expiration).

### Release hardening

Release builds fail closed without `android/key.properties` (pass `-Pallow-debug-signing=true` only for
local profiling; such builds cannot be published). See `android/app/build.gradle.kts`: real signing key,
R8 minify + resource shrinking, Dart obfuscation with `--split-debug-info`. `android/gradle.properties`
requests a 4 GB Gradle heap, which fits standard CI runners.

---

## iOS — `ios/Runner/Info.plist`

- The project targets iOS 15 or later for the Firebase SDK.
- Each purpose string (`NS*UsageDescription`) says exactly why Saddle needs the data;
  vague strings are a common rejection.
- Location declares both When In Use and Always. Always lets a ride that starts after a
  background reconnect record its route (see ADR 0011).
- `UIBackgroundModes` contains `bluetooth-central` (keeps the link to the vehicle display
  alive in the background), `location` (records the route with the screen off) and
  `remote-notification` (FCM data/silent messages). `fetch` was removed (unused). The
  unsigned, sideloaded IPA is re-signed on install, so there is no Push Notifications
  capability to enable in Xcode; remote push works only in signed builds.
- `NSLocalNetworkUsageDescription` was removed (the app doesn't browse the local network).
- App Transport Security stays at its strict default (no `NSAllowsArbitraryLoads`).

### permission_handler needs Podfile macros

On iOS, `permission_handler` compiles **out** every permission handler unless you enable
it with a preprocessor macro. If a permission isn't enabled, `request()` returns
`permanentlyDenied` without showing a dialog; if you enable permissions you don't use,
App Review may ask for purpose strings you don't have.

`ios/Podfile` is tracked in this repo with the macros below in its `post_install` block:

```ruby
post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      config.build_settings['GCC_PREPROCESSOR_DEFINITIONS'] ||= [
        '$(inherited)',
        # Enable ONLY what Info.plist declares and the app requests:
        'PERMISSION_LOCATION=1',
        'PERMISSION_LOCATION_WHENINUSE=1',
        'PERMISSION_NOTIFICATIONS=1',
        'PERMISSION_CONTACTS=1',
        'PERMISSION_BLUETOOTH=1',
      ]
    end
  end
end
```

Then run `cd ios && pod install`. Keep this list, `Info.plist`, and the Dart permission
module in sync.

### Vehicle displays already connected to the phone

A vehicle display that is already linked to the phone (another app, or an earlier session)
stops advertising, so a Bluetooth scan never sees it. `AppDelegate.swift` (and
`MainActivity.kt` on Android) answer the `saddle/bluetooth` channel's `connectedDevices` call
with the displays the system already holds (`retrieveConnectedPeripherals` on iOS,
`getConnectedDevices(GATT)` on Android); pairing checks them before it scans. The iOS side
never triggers the Bluetooth prompt: it answers an empty list until Bluetooth is allowed.

### Running under LiveContainer

The app can run as a guest inside [LiveContainer](https://github.com/LiveContainer/LiveContainer)
(sideloaded, no separate signing). The guest runs in the host app's process, so:

- **Permissions and purpose strings** come from the host app. Bluetooth and location prompts
  show LiveContainer's own text, and a permission the host never declared can't be granted.
- **Background modes** come from the host too. LiveContainer declares `bluetooth-central` and
  `location` (checked against its `LiveContainer/Info.plist`, v3.8.15), so background
  reconnects and ride route recording work as they do in a normal install. If a host build
  ever drops them, the link reconnects when the app is opened again (`ReactiveBleVehicleLink`).
- **Push notifications** need the `aps-environment` entitlement, which a guest app doesn't get.
  FCM token errors are caught and logged (`PushTokenSync`); local notifications still work.
- **Keychain**: `flutter_secure_storage` uses the host's keychain access group. If it can't
  read the stored key, `EncryptedHiveStore` discards its records and starts fresh.
- **Music app track**: the media library prompt uses the host's `NSAppleMusicUsageDescription`, which
  LiveContainer declares (v3.8.15), so the song on line 1 works as in a normal install.
- Nothing in the app needs App Groups, iCloud or other entitlements. The CallKit call observer
  and CoreTelephony network type used for the cluster need none either.

### iOS feature parity

| Feature | iOS | Notes |
| --- | --- | --- |
| Pairing, live telemetry, display lines, range on line 2 | Yes | |
| Fast reconnect in the background | Yes | Pending CoreBluetooth connect, `bluetooth-central` |
| Ride recording and route map | Yes | `location` background mode; Always permission for rides that start in the background, blue indicator |
| Phone battery and network type on the cluster | Yes | No public signal-strength API: full bars when a cellular radio is up |
| Incoming call on the cluster | Partly | CallKit observer; iOS never shares the caller's name or number, so it shows as "Unknown" unless the scooter reads the name itself (Display settings, "Caller names from iPhone", [ADR 0015](adr/0015-caller-names-over-ancs.md)) |
| Outgoing call on the cluster | Partly | CallKit says the call is outgoing but not to whom, so it shows as "Outgoing call" for 30 s |
| Missed calls count | Partly | Counted while Saddle runs; cleared when the app returns to the foreground |
| Answer or reject from the handlebar, reject with SMS | No | iOS lets no app answer, end or text a call; the settings are hidden |
| Song on line 1 while music plays | Music app only | `MPMusicPlayerController.systemMusicPlayer` after the media library prompt; iOS shares no other player's track (Spotify, YouTube Music), `MPNowPlayingInfoCenter` only holds the app's own |
| Turn-by-turn from Maps | No | iOS gives no app access to other apps' notifications; the setting is hidden |
| Remote push | Signed builds only | Not when sideloaded with a free account or under LiveContainer |

### Sideloading

Run `bash scripts/build_and_publish.sh` on a Mac: it builds an unsigned release `.ipa`, which
AltStore, SideStore, Sideloadly or LiveContainer re-sign on install. Debug builds don't launch
on a device without a debugger attached, so always sideload a release build. A free Apple ID
re-signs with a new bundle id, which changes nothing in the app (no App Groups or shared
keychain); Firebase falls back to placeholders and skips itself when its config is missing.
