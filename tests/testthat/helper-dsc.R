read_pa66 <- function(name) {
  measure::measure_read_delim(
    system.file("extdata", name, package = "measure.thermal", mustWork = TRUE),
    location = 2,
    value = c(temperature = 1, heat_flow = 3),
    decimal = ",",
    sample_id = "PA66",
    injection_id = "run-1",
    axis_name = "time",
    axis_unit = "min",
    value_unit = c(temperature = "\u00b0C", heat_flow = "mW/mg")
  )
}

# A record with time as the axis, or temperature as the axis if `time` is NULL.
dsc_record <- function(
  time,
  temperature,
  heat_flow,
  time_unit = "s",
  temperature_unit = "\u00b0C",
  heat_flow_unit = "W/g"
) {
  channels <- if (is.null(time)) {
    list(heat_flow = heat_flow)
  } else {
    list(temperature = temperature, heat_flow = heat_flow)
  }
  units <- c(temperature = temperature_unit, heat_flow = heat_flow_unit)
  axis <- time %||% temperature
  measure::measure_record(
    samples = data.frame(sample_id = "sample-1"),
    injections = data.frame(injection_id = "run-1", sample_id = "sample-1"),
    channels = data.frame(channel_id = names(channels)),
    curves = tibble::tibble(
      curve_id = names(channels),
      injection_id = "run-1",
      channel_id = names(channels),
      axis_unit = if (is.null(time)) temperature_unit else time_unit,
      value_unit = unname(units[names(channels)]),
      .measures = lapply(channels, function(value) {
        measure::new_measure_tbl(location = axis, value = value)
      })
    )
  )
}

# A constructed triangular melt, 1 W/g high and 200 s wide at the base, on a
# sloping baseline. Its area is exactly 100 J/g and its apex is at 150 degrees.
# Heating runs at 6 K/min from 100 to 200 degrees.
triangle <- function(sign = 1, ...) {
  time <- 0:1000
  signal <- pmax(0, 1 - abs(time - 500) / 100) + 0.2 + time / 5000
  dsc_record(time, 100 + time / 10, sign * signal, ...)
}
