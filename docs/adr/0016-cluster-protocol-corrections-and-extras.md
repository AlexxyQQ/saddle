# 0016. Cluster protocol corrections and new cluster data

An interoperability analysis of the shipped Android and iOS apps for these
scooters showed places where Saddle's frames differ from what the clusters
expect, and data the clusters send that Saddle ignored. Nothing was copied from
those apps; only byte positions and values were taken, and each one was checked
against decompiled code before it was encoded. No scooter was available, so
nothing below has run against hardware.

## Corrections

**Arrow ids come in three schemes.** A is the raw `Maneuver.mappls` number, B
the old decimal table, C the decimal table read as hex.

- Scheme A: Apache RR310 and RTR310, the classic Ntorq SmartXonnect (vehicle id
  9) and Jupiter U408 and U532 (id 22), and the Raider.
- Scheme C: Apache U796, U797 and N597.
- Raider: the old table applies only when the cluster reports model code 0xE3
  in `5A 11` byte 9 (an LCD cluster). Until the cluster has reported, the TFT
  default of raw numbers is used. `NavigationFrames.encode` takes the model code
  for this.
- Left alone: Apache U449 and U469 (scheme unknown), and Ntorq N251, U458 and
  U377 ids 43 to 45, which match no vehicle id in the analysed apps.

**AM and PM.** Byte 9 of `5B 4A` is AM 0 and PM 1 for every family. The inverted
cases were removed.

**Apache navigation cancel.** When navigation stops without arriving, Apache
models except U449 and U469 get `5A 4E` followed by zeros. The link's existing
XOR and checksum step for Apache navigation frames is the same order the shipped
app uses, so no extra step was added. The navigation session already sends the
stopped step once.

**`5A 18`.** Intake and engine temperature have 40 subtracted. The classic
SmartXonnect LCD (Ntorq SmartXonnect, U408, U532) stores intake raw and
subtracts 40 only from the engine temperature.

**`5A 11` and `5A 19`.** Apache ride mode is the low nibble, and a value above 3
is 0. Raider and U449 gear is the low nibble. Raider and U449 `5A 19` is read as
Trip A and range instead of the Jupiter economy layout.

**Overspeed off.** 0xFF for Apache models other than the 310s. U408 and the 310s
keep 120.

**Find me.** Byte 17 is set on every Jupiter family model where the app sets
it: U279, U566, U745, Zest U714 and Ntorq U812.

## New inbound data

`VehicleTelemetry` gains typed, nullable fields that merge like the others, with
unit scaling in getters: tyre pressure per wheel (`5A 5F`, 310s), warning states
and lamps (`5A 11` bits), throttle, 0-60 time and instant mileage (`5A 10`),
trip extras (`5A 12`), lap time, best lap number and trigger (`5A 16`, Apache),
and cluster battery and engine temperature on the 310s.

## New outbound encoders

Encoders and capability flags only. Nothing except the disconnect frame is sent
automatically: music, social counts, SMS sender, brightness and the ANCS form are
sent only when a caller asks. Writes to `5A F2`, `5B 73`, `5B 44`, OTA and image
transfer are not added.

The link gains `startFindMe` (flags up to ten status frames), `pauseCycle` and
`resumeCycle` (a safety timeout resumes it, and a pause does not count towards
`maxStatusFailures`), and a disconnect frame sent best effort, bounded to 400 ms,
on a deliberate disconnect.

## Not shipped

- Sensor fault bits in `5A 11` byte 2: positions not observed.
- Day or night brightness via `5A F1`: the layout was not observed in the newer
  stack, and the older Raider byte 3 is a mode.
- Raider music frames: playback states unknown.
- Trip B for the Raider and U449: the two apps disagree on its unit.
- Battery voltage unit on the 310s: stored raw, no scaling.
- A scaling for tyre pressure: the unit is probably psi, not confirmed.

## Disagreements and decisions

- **Raider encryption.** The Android app XORs only music frames; the iOS app
  differs. The rule in `FrameCrypto` is unchanged.
- **`5A F1` layouts.** Android and iOS disagree on bytes 3, 5, 6 and 9 to 11 for
  the U577. The brightness form follows Android (observed in decompiled code);
  the ANCS form follows iOS. Neither is checksummed. `autoTurnSignalCutoff` is a
  required argument because sending the wrong value may change a stored cluster
  setting.
- **Ride marker.** Its text uses a space, not a hyphen, because the display
  cannot show punctuation. This was a code comment and now lives here.
- **Unread count.** Only SmartXonnect, Raider and Ronin carry it; nothing fills
  `PhoneStatus.unreadMessages` yet.

## Hardware checks needed

Arrows on the Apache, Raider TFT and LCD, and SmartXonnect; AM and PM on U716,
U577 and U796; Apache navigation cancel; Apache ride mode and gear against the
cluster; brightness and ANCS effects, including caller names; tyre pressure
unit; find me; the disconnect frame; unread counts; music, social and SMS
rendering; XOR on Apache music frames.
