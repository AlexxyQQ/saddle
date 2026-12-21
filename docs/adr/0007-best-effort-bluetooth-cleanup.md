# 0007. Treat Bluetooth cleanup as best effort

The vehicle link cancels its adapter, connection and notification
subscriptions and clears the Android GATT cache while it tears down or retries
an attempt. These calls can fail when the platform has already dropped the
device, the adapter is off or the plugin channel is busy. A failure there does
not change what the link does next: the attempt is already over and the next
dial starts from a clean state.

`ReactiveBleVehicleLink` therefore catches errors from these cleanup calls and
logs them at debug level under the `VehicleLink` logger name instead of
raising them. All cancel futures are awaited together so one failure cannot
leave another unobserved.

Errors that do change the link's behaviour are not ignored. An adapter status
stream error is logged as a warning. A notification stream error is logged as
a warning and fails the attempt, so the link reconnects instead of silently
losing telemetry. Frames queued for one connection are dropped with a
`BluetoothException` if the link reconnects before they are written.
