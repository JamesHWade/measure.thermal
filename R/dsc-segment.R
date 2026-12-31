#' Describe one DSC heating or cooling segment
#'
#' A core [measure::measure_record()] holds the curves of a differential
#' scanning calorimetry (DSC) run. It does not say which way the heat-flow axis
#' points, how much sample was in the pan, or whether the sample was being heated.
#' `measure_dsc_segment()` adds those declarations and checks them against the
#' curves.
#'
#' @section Axis:
#' Use time as the axis of the record, with temperature and heat flow as two
#' channels. The temperature of a sample can repeat or step back while it melts,
#' and enthalpy is an integral over time. If the export has no time column, use
#' temperature as the axis and set `temperature = NULL`.
#'
#' @section Heating or cooling:
#' The direction comes from time, never from the order of the rows. Some NETZSCH
#' exports list a cooling segment with temperature rising down the file and time
#' running backward. Without a time axis the direction is unknown unless you
#' declare it. A declared direction that disagrees with the time axis is an
#' error.
#'
#' A record must hold one segment. Temperature may step back by up to 2 degrees,
#' which allows for the overshoot seen when a cooling ramp starts. A larger step
#' back means that there is more than one segment, which is an error.
#'
#' @section Units:
#' Units are read from the record. Temperature must be in `"\u00b0C"` or `"K"`.
#' Time may be in `"s"`, `"min"` or `"h"`. Heat flow may already be per gram
#' (`"W/g"` or `"mW/mg"`), or may be `"W"`, `"mW"` or `"\u00b5W"`, which need
#' `sample_mass_mg`. Any other time or heat-flow unit is kept, and
#' [measure_dsc_melt()] then withholds the enthalpy.
#'
#' @param record A [measure::measure_record()] holding the curves of one segment.
#' @param heat_flow Channel ID of the heat flow.
#' @param temperature Channel ID of the sample temperature, or `NULL` if
#'   temperature is the axis of the heat-flow curve.
#' @param exotherm Direction in which an exothermic event points, `"up"` or
#'   `"down"`. Leave it `NULL` if the export does not say.
#' @param sample_mass_mg Sample mass in milligrams. It is used only if the heat
#'   flow is not already per gram.
#' @param rate Programmed heating or cooling rate as a positive number of kelvin
#'   per minute. With a time axis it only checks the time unit. Without one, it
#'   converts an area over temperature to an enthalpy.
#' @param direction `"heating"` or `"cooling"`. Needed only if there is no time
#'   axis.
#' @param injection_id Injection ID of the run to use. Needed only if the record
#'   holds more than one.
#'
#' @return An object of class `measure_dsc_segment`: a list with the sample and
#'   injection IDs, the declarations, the units, and `data`, a tibble of `time`,
#'   `temperature` and `heat_flow` as recorded, in time order.
#'
#' @seealso [measure_dsc_melt()] to measure a melting event.
#'
#' @examples
#' path <- system.file("extdata", "pa66-heating.txt", package = "measure.thermal")
#' record <- measure::measure_read_delim(
#'   path,
#'   location = 2,
#'   value = c(temperature = 1, heat_flow = 3),
#'   decimal = ",",
#'   sample_id = "PA66",
#'   axis_name = "time",
#'   axis_unit = "min",
#'   value_unit = c(temperature = "\u00b0C", heat_flow = "mW/mg")
#' )
#' measure_dsc_segment(record, exotherm = "down", rate = 10)
#'
#' @export
measure_dsc_segment <- function(
  record,
  heat_flow = "heat_flow",
  temperature = "temperature",
  exotherm = NULL,
  sample_mass_mg = NULL,
  rate = NULL,
  direction = NULL,
  injection_id = NULL
) {
  if (!measure::is_measure_record(record)) {
    cli::cli_abort(
      "{.arg record} must be a {.cls measure_record}, not {.obj_type_friendly {record}}."
    )
  }
  measure::validate_measure_record(record)
  rlang::check_string(heat_flow)
  rlang::check_string(temperature, allow_null = TRUE)
  exotherm <- check_choice(exotherm, c("up", "down"))
  direction <- check_choice(direction, c("heating", "cooling"))
  sample_mass_mg <- check_positive(sample_mass_mg)
  rate <- check_positive(rate)

  injection_id <- segment_injection(record, injection_id)
  curves <- record$curves[record$curves$injection_id == injection_id, ]
  heat_curve <- segment_curve(curves, heat_flow, "heat_flow")
  axis <- heat_curve$.measures[[1]]$location

  if (is.null(temperature)) {
    data <- tibble::tibble(
      time = NA_real_,
      temperature = axis,
      heat_flow = heat_curve$.measures[[1]]$value
    )
    units <- c(
      time = NA_character_,
      temperature = heat_curve$axis_unit,
      heat_flow = heat_curve$value_unit
    )
  } else {
    temperature_curve <- segment_curve(curves, temperature, "temperature")
    if (!identical(temperature_curve$.measures[[1]]$location, axis)) {
      cli::cli_abort(
        "Channels {.val {temperature}} and {.val {heat_flow}} must be recorded at the same times."
      )
    }
    if (
      !identical(temperature_curve$axis_unit, heat_curve$axis_unit) ||
        heat_curve$axis_unit %in% names(temperature_units)
    ) {
      cli::cli_abort(c(
        "Channels {.val {temperature}} and {.val {heat_flow}} must share a time axis.",
        i = "If temperature is the axis, set {.code temperature = NULL}."
      ))
    }
    data <- tibble::tibble(
      time = axis,
      temperature = temperature_curve$.measures[[1]]$value,
      heat_flow = heat_curve$.measures[[1]]$value
    )
    units <- c(
      time = heat_curve$axis_unit,
      temperature = temperature_curve$value_unit,
      heat_flow = heat_curve$value_unit
    )
  }

  if (!units[["temperature"]] %in% names(temperature_units)) {
    cli::cli_abort(c(
      "Temperature must have the unit {.val \u00b0C} or {.val K}, not {.val {units[['temperature']]}}.",
      i = if (is.null(temperature)) {
        "With {.code temperature = NULL}, temperature must be the axis of the heat-flow curve."
      } else {
        "Declare the unit when you read the file."
      }
    ))
  }
  units[["temperature"]] <- temperature_units[[units[["temperature"]]]]
  if (anyNA(data$temperature)) {
    cli::cli_abort(
      "The temperature channel has {sum(is.na(data$temperature))} missing value{?s}."
    )
  }
  if (diff(range(data$temperature)) <= step_back_limit) {
    cli::cli_abort(
      "The temperature changes by {step_back_limit} degrees or less, so this is not a heating or cooling segment."
    )
  }

  has_time <- !is.null(temperature)
  if (has_time) {
    data <- data[order(data$time), ]
    direction <- observed_direction(data$temperature, direction)
    check_rate(data, units[["time"]], rate)
  } else {
    data <- data[
      order(data$temperature, decreasing = identical(direction, "cooling")),
    ]
  }

  structure(
    list(
      sample_id = record$injections$sample_id[
        record$injections$injection_id == injection_id
      ],
      injection_id = injection_id,
      direction = direction %||% NA_character_,
      exotherm = exotherm %||% NA_character_,
      sample_mass_mg = sample_mass_mg %||% NA_real_,
      rate = rate %||% NA_real_,
      has_time = has_time,
      units = units,
      data = data
    ),
    class = "measure_dsc_segment"
  )
}

#' @rdname measure_dsc_segment
#' @param x A `measure_dsc_segment`.
#' @param ... Not used.
#' @export
print.measure_dsc_segment <- function(x, ...) {
  temperature <- range(x$data$temperature)
  cat("<measure_dsc_segment>\n")
  cat("  Sample: ", x$sample_id, " (run ", x$injection_id, ")\n", sep = "")
  cat(
    "  Segment: ",
    or_unknown(x$direction, "direction unknown"),
    ", ",
    sprintf("%.1f to %.1f %s", temperature[1], temperature[2], x$units[[2]]),
    ", ",
    nrow(x$data),
    " points\n",
    sep = ""
  )
  cat(
    "  Heat flow: ",
    or_unknown(x$units[["heat_flow"]], "unit unknown"),
    ", exotherm ",
    or_unknown(x$exotherm, "direction unknown"),
    "\n",
    sep = ""
  )
  invisible(x)
}

# Units -------------------------------------------------------------------

# Built from values, because R converts argument names to the native encoding.
unit_table <- function(units, factors) {
  names(factors) <- units
  factors
}

temperature_units <- unit_table(
  c("\u00b0C", "degC", "Cel", "K"),
  c("\u00b0C", "\u00b0C", "\u00b0C", "K")
)

# Seconds in one time unit.
time_units <- c(s = 1, min = 60, h = 3600)

# Factor to watts per gram, for heat flow already divided by mass.
specific_units <- unit_table(c("W/g", "mW/mg"), c(1, 1))

# Factor to milliwatts, which are watts per gram after division by milligrams.
power_units <- unit_table(
  c("W", "mW", "\u00b5W", "\u03bcW", "uW"),
  c(1000, 1, 1e-3, 1e-3, 1e-3)
)

unit_factor <- function(unit, table) {
  if (unit %in% names(table)) table[[unit]] else NA_real_
}

# Checks ------------------------------------------------------------------

# Largest step back in temperature allowed within one segment. Measured cooling
# ramps on a TA DSC2500 step back by up to 0.89 degrees as they start.
step_back_limit <- 2

segment_injection <- function(
  record,
  injection_id,
  call = rlang::caller_env()
) {
  rlang::check_string(injection_id, allow_null = TRUE, call = call)
  known <- record$injections$injection_id
  if (is.null(injection_id)) {
    if (length(known) != 1) {
      cli::cli_abort(
        "{.arg record} holds {length(known)} injections. Choose one with {.arg injection_id}.",
        call = call
      )
    }
    return(known)
  }
  if (!injection_id %in% known) {
    cli::cli_abort(
      "{.arg record} has no injection {.val {injection_id}}.",
      call = call
    )
  }
  injection_id
}

segment_curve <- function(curves, channel, arg, call = rlang::caller_env()) {
  out <- curves[curves$channel_id == channel, ]
  if (nrow(out) == 0) {
    cli::cli_abort(
      c(
        "The record has no channel {.val {channel}} for {.arg {arg}}.",
        i = "It has {.val {curves$channel_id}}."
      ),
      call = call
    )
  }
  out
}

observed_direction <- function(
  temperature,
  declared,
  call = rlang::caller_env()
) {
  net <- temperature[length(temperature)] - temperature[1]
  signed <- if (net >= 0) temperature else -temperature
  step_back <- max(cummax(signed) - signed)
  if (step_back > step_back_limit) {
    cli::cli_abort(
      c(
        "The record holds more than one segment.",
        x = "Over time, the temperature steps back by {round(step_back, 1)} degrees.",
        i = "Split the run and describe each heating or cooling segment on its own."
      ),
      call = call
    )
  }
  observed <- if (net >= 0) "heating" else "cooling"
  if (!is.null(declared) && !identical(declared, observed)) {
    cli::cli_abort(
      "{.arg direction} is {.val {declared}}, but the time axis shows {observed}.",
      call = call
    )
  }
  observed
}

# A wrong time unit changes an enthalpy by a factor of 60 without any other sign.
check_rate <- function(data, unit, rate, call = rlang::caller_env()) {
  seconds <- unit_factor(unit, time_units)
  if (is.null(rate) || is.na(seconds)) {
    return(invisible())
  }
  n <- nrow(data)
  minutes <- (data$time[n] - data$time[1]) * seconds / 60
  observed <- abs(data$temperature[n] - data$temperature[1]) / minutes
  if (observed > 2 * rate || observed < rate / 2) {
    cli::cli_abort(
      c(
        "The time axis and {.arg rate} disagree.",
        x = "Read in {.val {unit}}, the temperature changes by {signif(observed, 3)} K/min, not {rate} K/min.",
        i = "Check the time unit of the record."
      ),
      call = call
    )
  }
  invisible()
}

check_choice <- function(
  x,
  choices,
  arg = rlang::caller_arg(x),
  call = rlang::caller_env()
) {
  if (is.null(x)) {
    return(NULL)
  }
  rlang::arg_match0(x, choices, arg_nm = arg, error_call = call)
}

check_positive <- function(
  x,
  arg = rlang::caller_arg(x),
  call = rlang::caller_env()
) {
  if (is.null(x)) {
    return(NULL)
  }
  if (!is.numeric(x) || length(x) != 1 || !is.finite(x) || x <= 0) {
    cli::cli_abort("{.arg {arg}} must be one positive number.", call = call)
  }
  as.double(x)
}

or_unknown <- function(x, otherwise) {
  if (is.na(x)) otherwise else x
}
