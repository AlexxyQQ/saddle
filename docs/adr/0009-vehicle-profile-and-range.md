# 0009. Keep a vehicle profile per bike and estimate the remaining range

Many TVS clusters send no remaining range, or send 0. The NTorq and Jupiter
families fall through to the default telemetry branch and the `{range}` display
token, the dashboard and the low fuel alert then had nothing to show. Riders
also had nowhere to record the details the app needs for range and for a
servicing guide.

## Decision

Each garage bike carries a `VehicleProfile`: registration, purchase date and
odometer, tank litres, rated and learned km/l, full charge range for electric
scooters, last service date and odometer, service intervals, insurance and PUC
expiry, and notes. Every field is optional. `bikes` gains one nullable column
per field (schema version 3, `onUpgrade` `from < 3`), so existing rows migrate
untouched and read back as an empty profile.

`VehicleSpecs` holds typical values per model: tank, real world km/l, service
interval and the free service milestones. They are defaults only. They prefill
the form through `VehicleProfile.withDefaults` and fill gaps when estimating,
and anything the rider enters wins. The values are published typicals and
rounded, not a promise from TVS.

## Range of fuel scooters

The range used to follow speed penalties, a mileage re-learned mid ride, the
cluster's own range and average mileage, and a time constant, so it kept moving
while the scooter stood still and jumped on every reconnect. It is now counted
down from one fact, the fuel anchor: "litres in the tank at odometer X". The
anchor is stored per bike (`fuel_anchor_odo`, `fuel_anchor_litres`, schema
version 6).

    litres = anchorLitres - max(0, odometer - anchorOdometer) / kmpl
    range  = litres * kmpl

With an unchanged anchor the range falls by one km for every km on the
odometer, including distance ridden without the phone. There is no speed
factor, smoothing or mid ride learning.

The km/l order is `fuelLog` (learned from full tank fills), `clusterEconomy`
(average shown by the cluster), then `profile` (rated, else model typical).
The live estimator freezes the value and reads it again only when a better
ranked source appears or the rider's learned mileage, rated mileage or tank
size changes. A moving cluster average has no effect.

The gauge is only a sanity check. A reading of `bars` out of N allows
`[(bars - 1) / N, bars / N]` of the tank, widened by 0.75 of a bar on each
side. A percentage allows five points each side. An empty gauge allows nothing.
Inside the band the gauge does nothing; outside it the litres are held at the
band edge. A reading counts after it has held for ten seconds:

- On a change, the litres are first worked out under the old band and anchored
  at the current odometer, so a normal bar drop does not jump. A downward
  correction by the new band is stored too, so the range keeps falling. A one
  bar rise is slosh and never anchors above the old band.
- A rise of two bars or 15 points, or any rise from an empty tank, is a refuel. A fill from the log that fits
  the new band is kept, otherwise the middle of the new reading is used. This
  holds whether the fill arrives before or after the gauge moves.
- A steady gauge below the anchor pulls the anchor down to the band edge.
- The first reading is taken at once when it agrees with the anchor or there is
  no anchor. An empty or disagreeing one has to hold first.

With no anchor, or an odometer that stays more than 2 km below the anchor's for ten
seconds (replaced cluster), the anchor is seeded from the middle of the reading. Without an
odometer the reading alone is used. Without a gauge the anchor is used
unclamped. The cluster `rangeKm` (1 to 999) is only the fallback when there is
nothing to calculate from. Results round to whole km and never go below 0.

`RangeEstimator.estimate` returns the live estimate carried by telemetry, and
otherwise applies the same calculation to a snapshot. `RideRangeEstimator`
holds the live state. The link keeps it across reconnects of the same bike,
feeds it only frames of the current connection, and stores an anchor only when
it changes.

Electric scooters are unchanged: the cluster range, else battery percent times
the full charge range (profile, else the model typical).

## Fill log

`learnedKmpl` is written by the care repository after each fill is added,
edited or deleted: `CareMath.learnedKmpl` needs at least two full tank to full
tank spans and clears the value when fewer remain. It never overwrites the
rider's rated km/l.

The same changes, and an automatic fill from the care monitor, also derive the
anchor: the latest full fill is a full tank, and each later partial fill adds
its litres to what was left. Unknown litres on a partial fill, or no full fill,
make it unknown. It is written only when the derived value differs before and
after the change, so editing a cost keeps newer gauge corrections. An unknown
result clears the anchor and the estimator seeds from the gauge again.

## Consequences

The same estimate feeds the display line `{range}` token, the low fuel alert
and the dashboard. `VehicleLinkRange.rangeEstimates` exposes changes on the
existing BLE telemetry stream. Estimated values are marked by
`RangeSource.isEstimated` so the UI can label them. The dashboard follows an
estimate one km at a time.

The range can hold still when the real mileage is better than the one used and
the litres reach the bottom of the band, until the gauge drops a bar. An
automatic fill counts as a full tank only when the gauge reaches its top bar;
a smaller one clears the anchor, and the gauge seeds it, until the rider enters
the litres. A disconnected snapshot uses the cluster average it last saw, which may differ from the frozen
live value. Drive restore accepts backups from schema version 5 and fills the
new columns with nothing.

Default specs need review when new models are added to `VehicleModel`; a test
fails if a model has no specs. Future profile fields add a column and a
migration step.
