# limits are checked against the segment

    Code
      measure_dsc_melt(triangle(), 120, 180)
    Condition
      Error in `measure_dsc_melt()`:
      ! `segment` must be a <measure_dsc_segment>, not a <measure_record> object.
    Code
      measure_dsc_melt(segment, 180, 120)
    Condition
      Error in `measure_dsc_melt()`:
      ! `from` and `to` must be two temperatures, with `from` below `to`.
    Code
      measure_dsc_melt(segment, 90, 180)
    Condition
      Error in `measure_dsc_melt()`:
      ! The limits must lie within the segment.
      x The segment covers 100 to 200 °C, not 90 to 180.
    Code
      measure_dsc_melt(segment, 150, 150.1)
    Condition
      Error in `measure_dsc_melt()`:
      ! Found 2 points between the limits. At least 3 are needed.

# results print with the reasons for anything withheld

    Code
      measure_dsc_melt(measure_dsc_segment(triangle(), exotherm = "down"), 120, 180)
    Output
      <measure_dsc_melt>
        Sample: sample-1 (run run-1)
        Baseline: 120.00 to 180.00 °C, 601 points
        Peak temperature: 150.00 °C
        Enthalpy: 100.00 J/g (area over time)
    Code
      measure_dsc_melt(measure_dsc_segment(triangle(heat_flow_unit = "mW"), exotherm = "down"),
      120, 180)
    Output
      <measure_dsc_melt>
        Sample: sample-1 (run run-1)
        Baseline: 120.00 to 180.00 °C, 601 points
        Peak temperature: 150.00 °C
        Enthalpy: not reported
        ! Heat flow is in mW, so an enthalpy per gram needs `sample_mass_mg`.
    Code
      measure_dsc_melt(measure_dsc_segment(triangle()), 120, 180)
    Output
      <measure_dsc_melt>
        Sample: sample-1 (run run-1)
        Baseline: 120.00 to 180.00 °C, 601 points
        No melting event reported
        ! Declare `exotherm`. Without it, a melting peak cannot be told from an
          exothermic one.

