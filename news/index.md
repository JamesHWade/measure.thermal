# Changelog

## measure.thermal 0.0.0.9000

- [`measure_dsc_melt()`](https://jameshwade.github.io/measure.thermal/reference/measure_dsc_melt.md)
  measures one melting event in a DSC heating segment. It reports the
  peak temperature and the enthalpy per gram above a straight baseline,
  or says why it cannot (JamesHWade/measure#341).

- [`measure_dsc_segment()`](https://jameshwade.github.io/measure.thermal/reference/measure_dsc_segment.md)
  declares the exotherm direction, sample mass and heating rate of a
  segment, and works out from time whether it was heated or cooled.

- The package registers with measure as the thermal analysis pack.
