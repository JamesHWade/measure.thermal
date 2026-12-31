# Measure a DSC melting event

This article measures the melting of polyamide 66 from one heating
segment. The result is a peak temperature and an enthalpy per gram. The
enthalpy depends on where you place the baseline, so the article also
shows how much it moves.

## Read the curves

The example is a measured second heating at 10 K/min, exported as text
from a NETZSCH DSC 204 F1 Phoenix
([`?"pa66-dsc"`](https://jameshwade.github.io/measure.thermal/reference/pa66-dsc.md)
gives the source and license). The file has a decimal comma and three
columns: temperature, time and heat flow.

``` r

library(measure.thermal)

read_segment <- function(file) {
  measure::measure_read_delim(
    system.file("extdata", file, package = "measure.thermal"),
    location = 2,
    value = c(temperature = 1, heat_flow = 3),
    decimal = ",",
    sample_id = "PA66",
    axis_name = "time",
    axis_unit = "min",
    value_unit = c(temperature = "°C", heat_flow = "mW/mg")
  )
}
heating <- read_segment("pa66-heating.txt")
heating
#> <measure_record>
#>   Samples: 1
#>   Injections: 1
#>   Channels: 2
#>   Curves: 2
#>   Sources: 1
```

Time is the axis. Temperature is a second channel because the
temperature of a sample can repeat or step back while it melts.

## Declare what the curves do not say

The record does not know which way an exothermic event points. This
export says so in its header (`#EXO:-1`, which means down). The heat
flow is already in mW/mg, so no sample mass is needed.

``` r

segment <- measure_dsc_segment(heating, exotherm = "down", rate = 10)
segment
#> <measure_dsc_segment>
#>   Sample: PA66 (run PA66)
#>   Segment: heating, 150.0 to 290.0 °C, 8401 points
#>   Heat flow: mW/mg, exotherm down
```

The function works out from the time axis that this is a heating
segment. With a time axis, `rate` only checks the time unit: reading
minutes as seconds would change the enthalpy by a factor of 60.

## Measure the peak

Choose two temperatures for the baseline.

``` r

melt <- measure_dsc_melt(segment, from = 230, to = 275)
melt
#> <measure_dsc_melt>
#>   Sample: PA66 (run PA66)
#>   Baseline: 230.00 to 275.00 °C, 2701 points
#>   Peak temperature: 264.08 °C
#>   Enthalpy: 69.25 J/g (area over time)
```

``` r

library(ggplot2)
autoplot(melt)
```

![Measured heat flow of polyamide 66 against temperature from 150 to 290
°C, with exothermic events pointing down. The curve rises slowly from
200 °C, has a shoulder near 255 °C and peaks at 264 °C. A dashed
baseline joins the curve at 230 and 275 °C, and the area between them is
shaded. At 230 °C the curve is already
rising.](dsc-melting_files/figure-html/heating-1.png)

Look at the two ends of the dashed baseline. At 275 °C the curve is flat
again. At 230 °C it is already rising, so some melting falls outside the
limits.

The peak temperature is the apex of the curve. It is not the onset,
which is the usual melting temperature of a pure metal or small
molecule.

## See how the limits change the enthalpy

``` r

starts <- c(170, 190, 210, 230, 240)
events <- lapply(starts, function(from) {
  tidy(measure_dsc_melt(segment, from = from, to = 275))
})
events <- do.call(rbind, events)
knitr::kable(
  events[c("from", "to", "peak_temperature", "enthalpy_j_g")],
  digits = 1,
  col.names = c("From (°C)", "To (°C)", "Peak (°C)", "Enthalpy (J/g)")
)
```

| From (°C) | To (°C) | Peak (°C) | Enthalpy (J/g) |
|----------:|--------:|----------:|---------------:|
|       170 |     275 |     264.1 |           81.3 |
|       190 |     275 |     264.1 |           79.5 |
|       210 |     275 |     264.1 |           77.4 |
|       230 |     275 |     264.1 |           69.2 |
|       240 |     275 |     264.1 |           59.3 |

The peak temperature hardly moves. The enthalpy falls by about 15% when
the lower limit moves from 170 to 230 °C. Report the limits with the
enthalpy, and use the same limits for samples that you compare.

The [paper](https://doi.org/10.3390/polym11010122) that used these data
gives a melting temperature of 264.1 °C and an enthalpy of 85.0 J/g. The
temperature agrees. The enthalpy is not reproduced here, and the paper
does not state the limits or baseline it used for the pure polymer.

## When a result is withheld

A cooling segment has no melting event, even if the signal has a clear
peak. This is the cooling segment of the same sample, which the
instrument software listed backward in time.

``` r

cooling <- measure_dsc_segment(
  read_segment("pa66-cooling.txt"),
  exotherm = "down",
  rate = 10
)
crystallization <- measure_dsc_melt(cooling, from = 200, to = 250)
crystallization
#> <measure_dsc_melt>
#>   Sample: PA66 (run PA66)
#>   Baseline: 200.01 to 249.99 °C, 2995 points
#>   No melting event reported
#>   ! The sample was cooled, so an event here is not melting.
autoplot(crystallization)
```

![Measured heat flow of polyamide 66 against temperature on cooling from
290 to 150 °C. A sharp exothermic peak points down at about 235 °C. A
dashed line joins the curve at 200 and 250 °C, no area is shaded, and
the title says that no melting event is
reported.](dsc-melting_files/figure-html/cooling-1.png)

If the heat flow is in mW and the mass is missing, the peak temperature
is still reported. The enthalpy is not.

``` r

in_milliwatts <- heating
in_milliwatts$curves$value_unit[2] <- "mW"
no_mass <- measure_dsc_segment(in_milliwatts, exotherm = "down")
no_mass <- measure_dsc_melt(no_mass, from = 230, to = 275)
no_mass
#> <measure_dsc_melt>
#>   Sample: PA66 (run PA66)
#>   Baseline: 230.00 to 275.00 °C, 2701 points
#>   Peak temperature: 264.08 °C
#>   Enthalpy: not reported
#>   ! Heat flow is in mW, so an enthalpy per gram needs `sample_mass_mg`.
no_mass$diagnostics
#> # A tibble: 1 × 3
#>   code         effect      message                                              
#>   <chr>        <chr>       <chr>                                                
#> 1 mass_missing no enthalpy Heat flow is in mW, so an enthalpy per gram needs `s…
```

[`?measure_dsc_melt`](https://jameshwade.github.io/measure.thermal/reference/measure_dsc_melt.md)
lists the other cases.

## How it was checked

The calculation was compared with six evaluations that an operator had
made in TA Instruments TRIOS: three runs of indium, and one each of
benzoic acid, naphthalene and azulene. Each comparison used the limits
stored with the operator’s result. Every enthalpy agreed within 0.04 J/g
and every peak temperature to 0.01 °C. The
[protocol](https://github.com/JamesHWade/measure/issues/204#issuecomment-8262079800)
and its tolerances were fixed first.

This shows that the arithmetic matches TRIOS for a straight baseline. It
does not show that an instrument is calibrated or that a pair of limits
is right for your sample. The six traces have no license, so the package
does not include them. The script
[`tools/qualify-dsc-melt.R`](https://github.com/JamesHWade/measure.thermal/blob/main/tools/qualify-dsc-melt.R)
downloads them and repeats the comparison.
