# 0010. Always look for the paired vehicle in the background

Riders want the display to light up with Saddle the moment the scooter turns on,
without opening the app. Before this change the link only dialled while the
dashboard was open, the Android service stopped with the task, and nothing
brought the link back after a reboot or after iOS ended the app.

## Decision

**One setting, on by default.** `vehicle.search.enabled` in `IPreferencesStore`
(feature `vehicle_search`). The toggle sits in Display settings under
"Connection" (injected through `VehicleSettingsSlots` by `app/composition`),
next to rows that ask for notification access and, on Android, for an exemption
from battery optimisation when either is missing.

**Dart decides, native keeps alive.** `LinkVehicleSearchKeeper` (started from
`Bootstrap`) combines the setting, the selected garage bike and the link status
into a `VehicleSearchStatus` (`off`, `idle`, `paused`, `searching`,
`connected`). While search is on and a bike is paired it calls
`IVehicleLink.connect`, which already redials forever with backoff; when the
adapter refuses (Bluetooth off, permission missing) it retries every 30 s. A
deliberate disconnect (the link goes to `disconnected` without the keeper
dialling) pauses the search until the link connects again, the bike changes or
the rider toggles search, so the dashboard's disconnect button still works.
`VehicleSearchNotifier` localises the status and sends it over
`saddle/vehicle_search`; the platform turns it into a service or a pending
connection. Native sends back `nearby` (the vehicle was seen: `redialNow` skips
the backoff wait) and `stopRequested`.

**Android.** The Flutter engine belongs to the process (`SaddleEngine`), not
the activity, and the app's channels are registered on the engine
(`PlatformChannels`). `VehicleSessionService` is a `connectedDevice` foreground
service with an ongoing notification ("Searching for <vehicle>…" /
"Connected to <vehicle>", action "Stop searching"). With search on it is
`START_STICKY`, survives the task being swiped away (`stopWithTask=false`,
the engine is not destroyed with the activity) and is restarted by
`BootReceiver` on `BOOT_COMPLETED` and `MY_PACKAGE_REPLACED`; if the service
starts first it starts the engine headless, so the Dart link runs without UI.
While searching it runs a `SCAN_MODE_LOW_POWER` scan filtered to the paired
address (controller-offloaded on most phones) and stops it once connected. With
search off the old behaviour stays: the service only covers a session started
in the app and stops, together with the engine, when the task goes away.
`VehicleSearchPrefs` mirrors what Dart sent so the boot receiver and the
service work before Dart runs. "Stop searching" (`VehicleSearchReceiver`, not
exported) turns the mirror off, stops the service and tells Dart, or leaves a
flag Dart takes on its next start.

**iOS.** `VehicleSearchCentral` (AppDelegate.swift) keeps a pending
`CBCentralManager.connect` to the paired peripheral; CoreBluetooth never times
it out and connects as soon as the vehicle advertises, waking the app through
the existing `bluetooth-central` background mode. The central uses a restore
identifier, so when iOS ended Saddle while waiting it relaunches the app into
the background on connect; Dart boots, and the keeper and the link attach to
the peripheral that is already connected. The central is only created at
launch for a restoration or when search is on and Bluetooth is already
authorised, so a fresh install never prompts early. A one-off local
notification ("Connected to <vehicle>") replaces Android's ongoing one, and is
withdrawn on disconnect. Nothing needs an entitlement: it works when sideloaded
and under LiveContainer.

## Limits

- iOS never relaunches an app the user force-quit from the app switcher, and
  state restoration stops until the app is opened again. The settings hint
  says so.
- iOS has no ongoing status notification without Live Activities, and no
  "Stop searching" action; the in-app toggle is the off switch.
- Under LiveContainer the guest app runs inside the host. Background modes,
  restoration relaunches and notifications are the host's; a relaunch starts
  LiveContainer, which only reaches Saddle if it is set to open Saddle
  directly. Treat background search there as best effort while the app is in
  the background, not after it is ended.
- Android OEM battery managers (Xiaomi, Oppo, Vivo, Samsung "deep sleep") can
  still kill the service; the battery-optimisation row asks for the exemption,
  and some phones also need "autostart" enabled by hand.
- A force stop from Android settings cancels everything, including the boot
  receiver, until the app is opened again.
- Turning Bluetooth off stops the scan and the link; the service restarts the
  scan when the adapter comes back and the keeper retries `connect` every 30 s.

## Consequences

`IVehicleLink` gains `redialNow()`. The link no longer starts or stops the
Android service itself. `MainActivity` is a thin host and every platform
channel works without an activity, so a headless start keeps ride assist and
phone status working.
