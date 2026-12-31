# a declared direction must agree with the time axis

    Code
      measure_dsc_segment(triangle(), direction = "cooling")
    Condition
      Error in `measure_dsc_segment()`:
      ! `direction` is "cooling", but the time axis shows heating.

# a record holding a heating and a cooling ramp is rejected

    Code
      measure_dsc_segment(record)
    Condition
      Error in `measure_dsc_segment()`:
      ! The record holds more than one segment.
      x Over time, the temperature steps back by 50 degrees.
      i Split the run and describe each heating or cooling segment on its own.

# a time unit that contradicts the rate is an error

    Code
      measure_dsc_segment(triangle(time_unit = "min"), rate = 6)
    Condition
      Error in `measure_dsc_segment()`:
      ! The time axis and `rate` disagree.
      x Read in "min", the temperature changes by 0.1 K/min, not 6 K/min.
      i Check the time unit of the record.

# temperature needs a supported unit and no gaps

    Code
      measure_dsc_segment(triangle(temperature_unit = NA_character_))
    Condition
      Error in `measure_dsc_segment()`:
      ! Temperature must have the unit "°C" or "K", not NA.
      i Declare the unit when you read the file.
    Code
      measure_dsc_segment(triangle(temperature_unit = "°F"))
    Condition
      Error in `measure_dsc_segment()`:
      ! Temperature must have the unit "°C" or "K", not "°F".
      i Declare the unit when you read the file.

# the axis must match the temperature argument

    Code
      measure_dsc_segment(triangle(), temperature = NULL)
    Condition
      Error in `measure_dsc_segment()`:
      ! Temperature must have the unit "°C" or "K", not "s".
      i With `temperature = NULL`, temperature must be the axis of the heat-flow curve.
    Code
      measure_dsc_segment(triangle(time_unit = "°C"))
    Condition
      Error in `measure_dsc_segment()`:
      ! Channels "temperature" and "heat_flow" must share a time axis.
      i If temperature is the axis, set `temperature = NULL`.

# arguments are checked

    Code
      measure_dsc_segment(data.frame())
    Condition
      Error in `measure_dsc_segment()`:
      ! `record` must be a <measure_record>, not a data frame.
    Code
      measure_dsc_segment(triangle(), heat_flow = "dsc")
    Condition
      Error in `measure_dsc_segment()`:
      ! The record has no channel "dsc" for `heat_flow`.
      i It has "temperature" and "heat_flow".
    Code
      measure_dsc_segment(triangle(), exotherm = "sideways")
    Condition
      Error in `measure_dsc_segment()`:
      ! `exotherm` must be one of "up" or "down", not "sideways".
    Code
      measure_dsc_segment(triangle(), sample_mass_mg = 0)
    Condition
      Error in `measure_dsc_segment()`:
      ! `sample_mass_mg` must be one positive number.
    Code
      measure_dsc_segment(triangle(), rate = -10)
    Condition
      Error in `measure_dsc_segment()`:
      ! `rate` must be one positive number.

# a segment prints its declarations

    Code
      measure_dsc_segment(triangle(), exotherm = "up")
    Output
      <measure_dsc_segment>
        Sample: sample-1 (run run-1)
        Segment: heating, 100.0 to 200.0 °C, 1001 points
        Heat flow: W/g, exotherm up
    Code
      measure_dsc_segment(dsc_record(NULL, 100:200, rep(0, 101), heat_flow_unit = NA_character_),
      temperature = NULL)
    Output
      <measure_dsc_segment>
        Sample: sample-1 (run run-1)
        Segment: direction unknown, 100.0 to 200.0 °C, 101 points
        Heat flow: unit unknown, exotherm direction unknown

