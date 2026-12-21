# 0013. Record distance covered without the app as one unconnected ride

Saddle records a ride only while it is connected to the scooter. A rider who
leaves the phone behind, or whose link never comes up, loses that distance from
the ride history and totals, although the scooter's odometer counted it.

## Decision

**The odometer is the only evidence.** `odometer_marks` keeps the last odometer
Saddle saw for each bike. `VehicleMissedRideDetector` compares every connected
telemetry update of the selected bike with that mark. A rise of 1 km or more is
a gap. A connected ride moves the odometer a tenth at a time, so it never
reaches that step. A lower reading replaces the mark without a gap. Either jump
has to hold for three seconds first, so one corrupt frame changes nothing.

**No first update special case.** After a reconnect the link's aggregate
telemetry can still hold the old odometer until the first frame arrives, so the
comparison runs continuously. `IVehicleLink.currentAddress` names the bike the
telemetry belongs to, and readings of any other bike are ignored.

**The mark is persisted sparingly and atomically.** It is kept in memory and
written on a gap, on each whole kilometre, and when the link drops or the
detector stops. A gap and the advanced mark are written in one transaction, so a
gap is neither reported twice nor lost. With ride recording off the mark still
advances and no gap is kept.

**The rider decides.** A gap waits in `missed_rides` until it is saved or
discarded. The dashboard asks once per gap with a dialog, one gap at a time, and
"Not now" leaves a card with the same choices.

**A saved gap is a ride without time.** It is one `rides` row with
`unconnected` set, the odometer distance and endpoints, start and end at the
detection time, no samples and zero duration and speeds. It counts toward
distance, ride count and odometer totals. Average speed, fastest ride, the
hour of day chart and speed bands leave it out, because it has no time or speed
to contribute.

**Older backups stay restorable.** Both new tables are part of the Drive backup.
A backup from schema 5 is accepted: it lacks the new tables and column, which
take their defaults.

## Consequences

Several trips between two connections become one ride, dated when Saddle saw the
new odometer, not when the scooter moved. Daily, weekly, longest ride and streak
figures use that date, and the today by hour chart can show less than the day's
total. If the app is killed before the mark is written, the next gap can include
up to 1 km that was already recorded. There is no upper limit on a gap, so a
wrong odometer that persists is left for the rider to discard.
