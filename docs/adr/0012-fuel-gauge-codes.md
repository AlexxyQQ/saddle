# 0012. Read fuel codes beyond the gauge as an empty tank

Scooters report fuel as a step in one byte. An empty or reserve tank is sent as
a code above the gauge size, such as `0x0F`. Capping every such code at the gauge
size showed an empty tank as full and could log a refuel that never happened.

## Decision

`VehicleModel.gaugeBars` is the only reading of the step:

| Step | Bars |
|---|---|
| below 0 | unknown |
| 0 to the gauge size | the step |
| gauge size + 1 | full, because some 5-bar scooters send 6 |
| anything higher | 0, empty |

Consumers read bars through `VehicleTelemetry.fuelGauge`, never the raw step.
When the gauge is empty, the care monitor ignores any remaining range so the low
fuel alert fires even if the cluster still reports distance.

## Consequences

The empty code is not yet confirmed on a scooter. The link logs the raw fuel
byte at debug level whenever it changes. The Jupiter family keeps the whole
byte, so a model that sets flag bits in the high nibble would read as empty and
needs its own mask.
