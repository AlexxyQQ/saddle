# Changelog

## Unreleased

- Live Vehicle status screen (from a new dashboard card) showing capability-filtered speed, RPM, gear, ride mode, throttle, lean angle, health warnings and MIL code, tyre pressure and temperature (Apache 310s), trip counters, track session laps with deduplication and reset, and per-bike personal bests.
- Opt-in crash alert on Android and iPhone: best-effort accelerometer + speed drop detection while riding, a 60-second countdown with "I am OK" and test mode, encrypted local emergency contacts (up to 5), Android SMS alerts with map links and per-contact status, iPhone prepared SMS composer, and manual Nepal emergency dial buttons (100, 102, 103).
- In-app language picker in Settings (Phone language, English, Nepali) with complete Nepali translations.
- Opt-in native cluster music screen (title, artist, album on RTR 310, playback state, progress and volume), Android opt-in unread SMS and social notification counts (WhatsApp, Messenger/Facebook, Instagram) plus `{whatsapp}` display token and SMS sender alerts, Find my vehicle, experimental cluster brightness controls (requiring explicit auto turn-signal cut-off selection), and improved iPhone ANCS caller-name handoff (`5A F1` once per connection on U577 and cyclic frame pause while ringing on supported clusters).
- Protocol fixes from interoperability analysis: arrow ID schemes across Apache, Raider TFT/LCD, and SmartXonnect; AM/PM clock encoding; Apache navigation cancel frame on stop; engine/intake temperature offsets; Apache ride mode and Raider/U449 trip decoding; and best-effort disconnect frame.
- Navigate inside Saddle on Android and iPhone: search a place or long-press the map, preview the distance and time, and follow turn-by-turn with off-route rerouting, even with the screen locked. The next turn shows on the scooter display, ahead of Google Maps turns, and stopping clears it. Places and routes are looked up online with Photon and Valhalla, which the app explains the first time. The turn-by-turn setting now also shows on iPhone.
- Developers: `scripts/build_unsigned_ipa.sh` builds the unsigned iPhone app file on a Mac, without an Apple account or Codemagic.
- iPhone: a new "Caller names from iPhone" setting lets scooters that support Apple's notification service show who is calling. It is off until you turn it on.
- Ride maps show again instead of an "API key required" picture. They need no key, follow the light and dark theme, and fall back to OpenStreetMap when the main map cannot be loaded. The route is always drawn.
- An empty fuel tank now shows as empty, with a red fuel icon and a low fuel alert, instead of a full gauge, and the dashboard draws as many bars as the scooter's own gauge.
- The remaining range of fuel scooters is calculated from your mileage, the last fuel amount and the odometer, so it falls steadily as you ride and no longer jumps on reconnect. The scooter's own range figure is used only when nothing can be calculated.
- When the scooter's odometer has moved 1 km or more since Saddle last saw it, Saddle asks whether to save that distance as one unconnected ride. It counts toward distance, rides and odometer totals, but not toward time or speed statistics.
- Back up rides, GPS routes, the garage, and care records to Google Drive on iOS and Android, with an optional automatic backup after each ride, and restore them after confirming that the phone's records are replaced.

- The scooter display keeps showing an outgoing call while it is dialing, until the call ends or the rider dismisses it.
- The ride map keeps panning within about 3 km of the recorded route.
- Recorded rides can be replayed on the map at speeds from 0.5× to 4×.
- Analytics opens to ride history, with day, week, and month summaries available separately.
- A scooter display setting picks what stays on line 2 (range, clock, trip, odometer, weather or music) between calls and navigation prompts.
- The scooter display keeps the caller up for the whole ringing and answered call. Turn directions, text lines and weather wait until the call ends.
- Fewer Bluetooth reconnects: overlapping connect requests are joined, a single slow write no longer drops the link, and pairing releases its check connection.
- Ride GPS starts while the scooter is connected and recording is enabled, so it can get a fix before the scooter starts moving.
- The scooter display shows the latest remaining range on line 2 after navigation ends. Both custom text lines yield to turn directions during navigation.
