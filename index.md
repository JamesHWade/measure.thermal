# measure.thermal

measure.thermal extends [measure](https://github.com/JamesHWade/measure)
to thermal analysis. It measures one melting event in a differential
scanning calorimetry (DSC) heating segment: the peak temperature and the
enthalpy per gram.

``` r

library(measure.thermal)

record <- measure::measure_read_delim(
  system.file("extdata", "pa66-heating.txt", package = "measure.thermal"),
  location = 2,
  value = c(temperature = 1, heat_flow = 3),
  decimal = ",",
  sample_id = "PA66",
  axis_name = "time",
  axis_unit = "min",
  value_unit = c(temperature = "°C", heat_flow = "mW/mg")
)

segment <- measure_dsc_segment(record, exotherm = "down", rate = 10)
melt <- measure_dsc_melt(segment, from = 230, to = 275)
melt
#> <measure_dsc_melt>
#>   Sample: PA66 (run PA66)
#>   Baseline: 230.00 to 275.00 °C, 2701 points
#>   Peak temperature: 264.08 °C
#>   Enthalpy: 69.25 J/g (area over time)

ggplot2::autoplot(melt)
```

![Measured heat flow of polyamide 66 on heating. The curve peaks at 264
°C, and the area above a dashed baseline from 230 to 275 °C is
shaded.](reference/figures/README-melt.png)

Measured heat flow of polyamide 66 on heating. The curve peaks at 264
°C, and the area above a dashed baseline from 230 to 275 °C is shaded.

You choose the baseline limits, and the enthalpy depends on them.
[Measure a DSC melting
event](https://jameshwade.github.io/measure.thermal/articles/dsc-melting.html)
shows by how much.

The package does not guess. If the sign convention, mass, units or
heating rate is missing, it withholds the results that need it and says
why. A cooling segment never gives a melting event.

It does not yet find peaks, report onset temperatures, or handle glass
transitions, crystallinity or thermogravimetric analysis. Planned work
is in [measure \#52](https://github.com/JamesHWade/measure/issues/52).

## Installation

``` r

# install.packages("pak")
pak::pak("JamesHWade/measure.thermal")
```
