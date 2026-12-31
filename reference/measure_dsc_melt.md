# Measure one DSC melting event

`measure_dsc_melt()` draws a straight baseline between two temperatures
in a heating segment. It reports the temperature of the largest signal
above that baseline and, if the units allow it, the enthalpy per gram.

## Usage

``` r
measure_dsc_melt(segment, from, to)

# S3 method for class 'measure_dsc_melt'
print(x, ...)

# S3 method for class 'measure_dsc_melt'
tidy(x, ...)

# S3 method for class 'measure_dsc_melt'
autoplot(object, ...)
```

## Arguments

- segment:

  A
  [`measure_dsc_segment()`](https://jameshwade.github.io/measure.thermal/reference/measure_dsc_segment.md).

- from, to:

  Baseline limits, in the temperature unit of the segment, with `from`
  below `to`.

- x:

  A `measure_dsc_melt`.

- ...:

  Not used.

- object:

  A `measure_dsc_melt`.

## Value

An object of class `measure_dsc_melt`, a list with:

- `event`: a one-row tibble with the sample and injection IDs, `status`,
  `peak_temperature`, `temperature_unit`, `enthalpy_j_g`, `basis`
  (`"time"` or `"heating_rate"`), the limits as requested and as found
  in the data, the number of points, the duration in seconds, and the
  declared mass and rate.

- `curve`: a tibble of the whole segment as recorded, with the
  `baseline` between the limits and `endotherm`, the signal relative to
  it with endothermic positive.

- `diagnostics`: a tibble with one row for each result withheld or
  qualified, giving a `code`, its `effect` and a `message`.

- `segment`: the segment that was measured.

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) returns
`event`. `autoplot()` draws the curve as recorded, with the baseline
and, if an event is reported, the area above it. The area is drawn over
temperature but integrated over time.

## What is reported

The peak temperature is the apex of the melting peak. It is not the
onset, which is the usual melting temperature of a pure metal or small
molecule. If the largest signal repeats on neighboring points, the
middle one is used. If it occurs at separate temperatures, the first one
reached is used and a note says so.

The baseline joins the first and last points between `from` and `to`,
and is straight in time. Enthalpy is the area above it over time, by the
trapezoid rule, so 1 W/g for 1 s is 1 J/g. You choose the limits. The
function does not search for a peak, and moving the limits changes the
enthalpy, so look at the baseline with `autoplot()` before you use the
number.

If the segment has no time axis, the area over temperature is divided by
the declared heating rate. The sample does not follow the programmed
rate while it melts, so this is an approximation, and the result carries
a note that says so. On six measured heating segments it was 6 to 17%
below the instrument software's result
([comparison](https://github.com/JamesHWade/measure/issues/204)).

## What is withheld

`status` says how much could be reported, and the diagnostics say why.

- `"reported"`: peak temperature and enthalpy.

- `"temperature_only"`: no enthalpy, because the heat-flow unit, sample
  mass, time unit or heating rate is missing or not supported.

- `"not_reported"`: no melting event. The segment is a cooling segment
  or its direction is unknown, the exotherm direction is unknown,
  heat-flow values are missing between the limits, or the signal between
  the limits is not endothermic.

## Examples

``` r
# Polyamide 66, second heating at 10 K/min (Krause 2025, CC BY 4.0)
path <- system.file("extdata", "pa66-heating.txt", package = "measure.thermal")
record <- measure::measure_read_delim(
  path,
  location = 2,
  value = c(temperature = 1, heat_flow = 3),
  decimal = ",",
  sample_id = "PA66",
  axis_name = "time",
  axis_unit = "min",
  value_unit = c(temperature = "\u00b0C", heat_flow = "mW/mg")
)
segment <- measure_dsc_segment(record, exotherm = "down", rate = 10)
melt <- measure_dsc_melt(segment, from = 230, to = 275)
melt
#> <measure_dsc_melt>
#>   Sample: PA66 (run PA66)
#>   Baseline: 230.00 to 275.00 °C, 2701 points
#>   Peak temperature: 264.08 °C
#>   Enthalpy: 69.25 J/g (area over time)

# The baseline starts where the curve is already rising
ggplot2::autoplot(melt)

```
