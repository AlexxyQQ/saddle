# 0015. Let the scooter read caller names from the iPhone itself

iOS never tells an app who is calling (ADR 0011). It does share notifications,
calls included, with Bluetooth accessories that use the Apple Notification
Center Service (ANCS). The accessory reads them from the phone directly.

## Decision

**Saddle requests the access, the scooter reads the name.** iOS gives an app one
part in ANCS: `NotificationSharingCentral` (AppDelegate.swift) connects to the
linked scooter with `CBConnectPeripheralOptionRequiresANCS` and reports
`ancsAuthorized`. The caller's name never passes through Saddle.

**The rider turns it on.** "Caller names from iPhone" is off by default and shown
only on iOS. Turning it on can bring up an iOS prompt, iOS then shares every
notification and not only calls, and not every cluster supports ANCS.

**It follows the link.** `VehicleCallerSharing` asks while the scooter is
connected and lets go when the link drops, so it never holds a connection the
rider closed.

**Saddle steps back only when access is granted.** While it is, the "Unknown"
caller frame is not sent, because it would overwrite the name the scooter shows.
Other display text still waits for the call to end. "Outgoing call" is still
sent. Without access everything works as before.

## Consequences

iOS reports that access was granted, not that the scooter uses it. On a cluster
without ANCS an incoming call then shows nothing from Saddle, so the setting
tells the rider to turn it off if no name appears. Turning it off does not
withdraw the iOS permission; that is the Share System Notifications switch in
the phone's Bluetooth settings.
