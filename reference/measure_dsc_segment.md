# Describe one DSC heating or cooling segment

A core
[`measure::measure_record()`](https://jameshwade.github.io/measure/reference/measure_record.html)
holds the curves of a differential scanning calorimetry (DSC) run. It
does not say which way the heat-flow axis points, how much sample was in
the pan, or whether the sample was being heated. `measure_dsc_segment()`
adds those declarations and checks them against the curves.

## Usage

``` r
measure_dsc_segment(
  record,
  heat_flow = "heat_flow",
  temperature = "temperature",
  exotherm = NULL,
  sample_mass_mg = NULL,
  rate = NULL,
  direction = NULL,
  injection_id = NULL
)

# S3 method for class 'measure_dsc_segment'
print(x, ...)
```

## Arguments

- record:

  A
  [`measure::measure_record()`](https://jameshwade.github.io/measure/reference/measure_record.html)
  holding the curves of one segment.

- heat_flow:

  Channel ID of the heat flow.

- temperature:

  Channel ID of the sample temperature, or `NULL` if temperature is the
  axis of the heat-flow curve.

- exotherm:

  Direction in which an exothermic event points, `"up"` or `"down"`.
  Leave it `NULL` if the export does not say.

- sample_mass_mg:

  Sample mass in milligrams. It is used only if the heat flow is not
  already per gram.

- rate:

  Programmed heating or cooling rate as a positive number of kelvin per
  minute. With a time axis it only checks the time unit. Without one, it
  converts an area over temperature to an enthalpy.

- direction:

  `"heating"` or `"cooling"`. Needed only if there is no time axis.

- injection_id:

  Injection ID of the run to use. Needed only if the record holds more
  than one.

- x:

  A `measure_dsc_segment`.

- ...:

  Not used.

## Value

An object of class `measure_dsc_segment`: a list with the sample and
injection IDs, the declarations, the units, and `data`, a tibble of
`time`, `temperature` and `heat_flow` as recorded, in time order.

## Axis

Use time as the axis of the record, with temperature and heat flow as
two channels. The temperature of a sample can repeat or step back while
it melts, and enthalpy is an integral over time. If the export has no
time column, use temperature as the axis and set `temperature = NULL`.

## Heating or cooling

The direction comes from time, never from the order of the rows. Some
NETZSCH exports list a cooling segment with temperature rising down the
file and time running backward. Without a time axis the direction is
unknown unless you declare it. A declared direction that disagrees with
the time axis is an error.

A record must hold one segment. Temperature may step back by up to 2
degrees, which allows for the overshoot seen when a cooling ramp starts.
A larger step back means that there is more than one segment, which is
an error.

## Units

Units are read from the record. Temperature must be in `"\u00b0C"` or
`"K"`. Time may be in `"s"`, `"min"` or `"h"`. Heat flow may already be
per gram (`"W/g"` or `"mW/mg"`), or may be `"W"`, `"mW"` or `"\u00b5W"`,
which need `sample_mass_mg`. Any other time or heat-flow unit is kept,
and
[`measure_dsc_melt()`](https://jameshwade.github.io/measure.thermal/reference/measure_dsc_melt.md)
then withholds the enthalpy.

## See also

[`measure_dsc_melt()`](https://jameshwade.github.io/measure.thermal/reference/measure_dsc_melt.md)
to measure a melting event.

## Examples

``` r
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
measure_dsc_segment(record, exotherm = "down", rate = 10)
#> <measure_dsc_segment>
#>   Sample: PA66 (run PA66)
#>   Segment: heating, 150.0 to 290.0 °C, 8401 points
#>   Heat flow: mW/mg, exotherm down
```
