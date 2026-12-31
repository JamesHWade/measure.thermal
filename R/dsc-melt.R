#' Measure one DSC melting event
#'
#' `measure_dsc_melt()` draws a straight baseline between two temperatures in a
#' heating segment. It reports the temperature of the largest signal above that
#' baseline and, if the units allow it, the enthalpy per gram.
#'
#' @section What is reported:
#' The peak temperature is the apex of the melting peak. It is not the onset,
#' which is the usual melting temperature of a pure metal or small molecule. If the
#' largest signal repeats on neighboring points, the middle one is used. If it
#' occurs at separate temperatures, the first one reached is used and a note says so.
#'
#' The baseline joins the first and last points between `from` and `to`, and is
#' straight in time. Enthalpy is the area above it over time, by the trapezoid
#' rule, so 1 W/g for 1 s is 1 J/g. You choose the limits. The function does not
#' search for a peak, and moving the limits changes the enthalpy, so look at the
#' baseline with `autoplot()` before you use the number.
#'
#' If the segment has no time axis, the area over temperature is divided by the
#' declared heating rate. The sample does not follow the programmed rate while it
#' melts, so this is an approximation, and the result carries a note that says so.
#' On six measured heating segments it was 6 to 17% below the instrument
#' software's result
#' ([comparison](https://github.com/JamesHWade/measure/issues/204)).
#'
#' @section What is withheld:
#' `status` says how much could be reported, and the diagnostics say why.
#'
#' * `"reported"`: peak temperature and enthalpy.
#' * `"temperature_only"`: no enthalpy, because the heat-flow unit, sample mass,
#'   time unit or heating rate is missing or not supported.
#' * `"not_reported"`: no melting event. The segment is a cooling segment or its
#'   direction is unknown, the exotherm direction is unknown, heat-flow values are
#'   missing between the limits, or the signal between the limits is not
#'   endothermic.
#'
#' @param segment A [measure_dsc_segment()].
#' @param from,to Baseline limits, in the temperature unit of the segment, with
#'   `from` below `to`.
#'
#' @return An object of class `measure_dsc_melt`, a list with:
#'
#' * `event`: a one-row tibble with the sample and injection IDs, `status`,
#'   `peak_temperature`, `temperature_unit`, `enthalpy_j_g`, `basis` (`"time"` or
#'   `"heating_rate"`), the limits as requested and as found in the data, the
#'   number of points, the duration in seconds, and the declared mass and rate.
#' * `curve`: a tibble of the whole segment as recorded, with the `baseline`
#'   between the limits and `endotherm`, the signal relative to it with
#'   endothermic positive.
#' * `diagnostics`: a tibble with one row for each result withheld or
#'   qualified, giving a `code`, its `effect` and a `message`.
#' * `segment`: the segment that was measured.
#'
#' `tidy()` returns `event`. `autoplot()` draws the curve as recorded, with the
#' baseline and, if an event is reported, the area above it. The area is drawn
#' over temperature but integrated over time.
#'
#' @examples
#' # Polyamide 66, second heating at 10 K/min (Krause 2025, CC BY 4.0)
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
#' segment <- measure_dsc_segment(record, exotherm = "down", rate = 10)
#' melt <- measure_dsc_melt(segment, from = 230, to = 275)
#' melt
#'
#' # The baseline starts where the curve is already rising
#' ggplot2::autoplot(melt)
#'
#' @export
measure_dsc_melt <- function(segment, from, to) {
  if (!inherits(segment, "measure_dsc_segment")) {
    cli::cli_abort(
      "{.arg segment} must be a {.cls measure_dsc_segment}, not {.obj_type_friendly {segment}}."
    )
  }
  data <- segment$data
  window <- melt_window(data$temperature, from, to, segment$units)

  scale <- enthalpy_scale(segment)
  problems <- rbind(
    event_problems(segment, data$heat_flow[window]),
    scale$problems
  )

  data$baseline <- NA_real_
  data$endotherm <- NA_real_
  area <- NA_real_
  # The sign convention says which way is endothermic. Direction does not matter
  # here, so a cooling segment still gets its baseline drawn.
  if (!is.na(segment$exotherm) && !anyNA(data$heat_flow[window])) {
    x <- if (segment$has_time) data$time[window] else data$temperature[window]
    y <- data$heat_flow[window]
    n <- length(window)
    baseline <- y[1] + (y[n] - y[1]) * (x - x[1]) / (x[n] - x[1])
    endotherm <- if (segment$exotherm == "down") y - baseline else baseline - y
    data$baseline[window] <- baseline
    data$endotherm[window] <- endotherm
    area <- trapezoid(x, endotherm)
    if (identical(segment$direction, "heating")) {
      problems <- rbind(
        problems,
        signal_problems(x, data$temperature[window], endotherm, area)
      )
    }
  }

  has_event <- !"no event" %in% problems$effect
  has_enthalpy <- has_event && !"no enthalpy" %in% problems$effect
  if (!has_event) {
    problems <- problems[problems$effect == "no event", ]
  }

  at <- data$temperature[window]
  time_factor <- unit_factor(segment$units[["time"]], time_units)
  event <- tibble::tibble(
    sample_id = segment$sample_id,
    injection_id = segment$injection_id,
    status = if (has_enthalpy) {
      "reported"
    } else if (has_event) {
      "temperature_only"
    } else {
      "not_reported"
    },
    peak_temperature = if (has_event) {
      apex_temperatures(at, data$endotherm[window])[1]
    } else {
      NA_real_
    },
    temperature_unit = segment$units[["temperature"]],
    enthalpy_j_g = if (has_enthalpy) area * scale$factor else NA_real_,
    basis = if (has_enthalpy) scale$basis else NA_character_,
    from = from,
    to = to,
    from_observed = min(at[c(1, length(at))]),
    to_observed = max(at[c(1, length(at))]),
    n_points = length(window),
    duration_s = abs(diff(range(data$time[window]))) * time_factor,
    sample_mass_mg = segment$sample_mass_mg,
    rate = segment$rate
  )

  structure(
    list(
      event = event,
      curve = data,
      diagnostics = tibble::as_tibble(problems),
      segment = segment
    ),
    class = "measure_dsc_melt"
  )
}

#' @rdname measure_dsc_melt
#' @param x A `measure_dsc_melt`.
#' @param ... Not used.
#' @export
print.measure_dsc_melt <- function(x, ...) {
  event <- x$event
  unit <- event$temperature_unit
  cat("<measure_dsc_melt>\n")
  cat(
    "  Sample: ",
    event$sample_id,
    " (run ",
    event$injection_id,
    ")\n",
    sep = ""
  )
  cat(
    "  Baseline: ",
    sprintf("%.2f to %.2f %s", event$from_observed, event$to_observed, unit),
    ", ",
    event$n_points,
    " points\n",
    sep = ""
  )
  if (event$status == "not_reported") {
    cat("  No melting event reported\n")
  } else {
    cat(sprintf("  Peak temperature: %.2f %s\n", event$peak_temperature, unit))
    cat(
      "  Enthalpy: ",
      if (is.na(event$enthalpy_j_g)) {
        "not reported"
      } else {
        sprintf(
          "%.2f J/g (%s)",
          event$enthalpy_j_g,
          c(
            time = "area over time",
            heating_rate = "area over temperature, divided by the rate"
          )[[event$basis]]
        )
      },
      "\n",
      sep = ""
    )
  }
  for (message in x$diagnostics$message) {
    cat(
      strwrap(message, width = 76, initial = "  ! ", prefix = "    "),
      sep = "\n"
    )
  }
  invisible(x)
}

#' @rdname measure_dsc_melt
#' @export
tidy.measure_dsc_melt <- function(x, ...) {
  x$event
}

#' @rdname measure_dsc_melt
#' @param object A `measure_dsc_melt`.
#' @export
autoplot.measure_dsc_melt <- function(object, ...) {
  event <- object$event
  curve <- object$curve
  segment <- object$segment
  measured <- curve[!is.na(curve$baseline), ]

  plot <- ggplot2::ggplot(
    curve,
    ggplot2::aes(.data$temperature, .data$heat_flow)
  )
  if (nrow(measured) > 0) {
    area <- data.frame(
      temperature = c(measured$temperature, rev(measured$temperature)),
      heat_flow = c(measured$heat_flow, rev(measured$baseline))
    )
    ends <- measured[c(1, nrow(measured)), ]
    if (event$status != "not_reported") {
      plot <- plot +
        ggplot2::geom_polygon(data = area, fill = "#2a78d6", alpha = 0.25)
    }
    plot <- plot +
      ggplot2::geom_path(
        ggplot2::aes(y = .data$baseline),
        data = measured,
        colour = "#52514e",
        linetype = "dashed"
      ) +
      ggplot2::geom_point(
        ggplot2::aes(y = .data$baseline),
        data = ends,
        colour = "#52514e",
        size = 2
      )
  } else {
    plot <- plot +
      ggplot2::geom_vline(
        xintercept = c(event$from_observed, event$to_observed),
        colour = "#52514e",
        linetype = "dashed"
      )
  }

  title <- if (event$status == "not_reported") {
    "No melting event reported"
  } else {
    sprintf(
      "Peak %.1f %s, %s",
      event$peak_temperature,
      event$temperature_unit,
      if (is.na(event$enthalpy_j_g)) {
        "enthalpy not reported"
      } else {
        sprintf("%.1f J/g", event$enthalpy_j_g)
      }
    )
  }
  heat_flow_unit <- or_unknown(segment$units[["heat_flow"]], "unit unknown")
  exotherm <- if (is.na(segment$exotherm)) {
    "exotherm direction unknown"
  } else {
    paste("exotherm", segment$exotherm)
  }

  plot +
    ggplot2::geom_path(colour = "#0b0b0b", na.rm = TRUE) +
    ggplot2::labs(
      title = title,
      subtitle = paste0(
        event$sample_id,
        ", ",
        or_unknown(segment$direction, "direction unknown")
      ),
      x = paste0("Temperature (", event$temperature_unit, ")"),
      y = paste0("Heat flow (", heat_flow_unit, "), ", exotherm)
    ) +
    ggplot2::theme_minimal() +
    ggplot2::theme(panel.grid.minor = ggplot2::element_blank())
}

# Calculation ---------------------------------------------------------------

trapezoid <- function(x, y) {
  n <- length(x)
  sum(diff(x) * (y[-1] + y[-n]) / 2)
}

# Positions from the first point at or above `from` to the last at or below `to`.
# Points in between stay in, even where the temperature steps back.
melt_window <- function(
  temperature,
  from,
  to,
  units,
  call = rlang::caller_env()
) {
  ok <- function(x) is.numeric(x) && length(x) == 1 && is.finite(x)
  if (!ok(from) || !ok(to) || from >= to) {
    cli::cli_abort(
      "{.arg from} and {.arg to} must be two temperatures, with {.arg from} below {.arg to}.",
      call = call
    )
  }
  range <- range(temperature)
  if (from < range[1] || to > range[2]) {
    cli::cli_abort(
      c(
        "The limits must lie within the segment.",
        x = "The segment covers {round(range[1], 2)} to {round(range[2], 2)} {units[['temperature']]}, not {from} to {to}."
      ),
      call = call
    )
  }
  inside <- which(temperature >= from & temperature <= to)
  window <- if (length(inside) > 0) {
    seq(min(inside), max(inside))
  }
  if (length(window) < 3) {
    cli::cli_abort(
      "Found {length(window)} point{?s} between the limits. At least 3 are needed.",
      call = call
    )
  }
  window
}

# Factor from the area to joules per gram, and what stops the conversion.
enthalpy_scale <- function(segment) {
  problems <- no_problems()
  unit <- segment$units[["heat_flow"]]
  if (unit %in% names(specific_units)) {
    watts_per_gram <- specific_units[[unit]]
  } else if (unit %in% names(power_units)) {
    watts_per_gram <- power_units[[unit]] / segment$sample_mass_mg
    if (is.na(segment$sample_mass_mg)) {
      problems <- rbind(
        problems,
        problem(
          "mass_missing",
          "no enthalpy",
          paste0(
            "Heat flow is in ",
            unit,
            ", so an enthalpy per gram needs `sample_mass_mg`."
          )
        )
      )
    }
  } else {
    watts_per_gram <- NA_real_
    problems <- rbind(
      problems,
      problem(
        "heat_flow_unit",
        "no enthalpy",
        paste0(
          describe_unit("heat-flow", unit),
          " An enthalpy needs heat flow in W/g, mW/mg, W, mW or \u00b5W."
        )
      )
    )
  }

  if (segment$has_time) {
    basis <- "time"
    seconds <- unit_factor(segment$units[["time"]], time_units)
    if (is.na(seconds)) {
      problems <- rbind(
        problems,
        problem(
          "time_unit",
          "no enthalpy",
          paste0(
            describe_unit("time", segment$units[["time"]]),
            " An enthalpy needs time in s, min or h."
          )
        )
      )
    }
  } else {
    basis <- "heating_rate"
    seconds <- 60 / segment$rate
    problems <- rbind(
      problems,
      if (is.na(segment$rate)) {
        problem(
          "rate_missing",
          "no enthalpy",
          "There is no time axis and no `rate`, so the area cannot be converted to an enthalpy."
        )
      } else {
        problem(
          "heating_rate_basis",
          "note",
          paste(
            "There is no time axis, so the enthalpy assumes that the sample",
            "followed the programmed rate. That was 6 to 17% low on six",
            "measured segments."
          )
        )
      }
    )
  }

  list(factor = watts_per_gram * seconds, basis = basis, problems = problems)
}

event_problems <- function(segment, heat_flow) {
  missing <- sum(is.na(heat_flow))
  rbind(
    no_problems(),
    if (is.na(segment$direction)) {
      problem(
        "direction_unknown",
        "no event",
        "Without a time axis, declare `direction` to show that the sample was heated."
      )
    } else if (segment$direction == "cooling") {
      problem(
        "cooling_segment",
        "no event",
        "The sample was cooled, so an event here is not melting."
      )
    },
    if (is.na(segment$exotherm)) {
      problem(
        "exotherm_unknown",
        "no event",
        "Declare `exotherm`. Without it, a melting peak cannot be told from an exothermic one."
      )
    },
    if (missing > 0) {
      problem(
        "missing_values",
        "no event",
        paste0("Heat-flow values missing between the limits: ", missing, ".")
      )
    }
  )
}

# One temperature for each separate place where the signal is largest. Rounded
# exports often repeat the largest value on neighboring points, so each run of
# neighbors counts once, at its middle.
apex_temperatures <- function(temperature, endotherm) {
  tied <- which(endotherm == max(endotherm))
  run <- cumsum(c(TRUE, diff(tied) > 1))
  unname(vapply(split(temperature[tied], run), stats::median, 0))
}

signal_problems <- function(x, temperature, endotherm, area) {
  if (area <= 0 || max(endotherm) <= 0) {
    return(problem(
      "not_endothermic",
      "no event",
      paste(
        "The signal between the limits is not endothermic overall. Check the",
        "limits and the `exotherm` direction."
      )
    ))
  }
  apex <- apex_temperatures(temperature, endotherm)
  below <- -trapezoid(x, pmin(endotherm, 0)) / trapezoid(x, pmax(endotherm, 0))
  rbind(
    if (length(apex) > 1) {
      problem(
        "repeated_maximum",
        "note",
        paste0(
          "The largest signal occurs at ",
          length(apex),
          " separate temperatures, from ",
          sprintf("%.2f to %.2f", min(apex), max(apex)),
          ". The first one reached is reported."
        )
      )
    },
    if (below > 0.01) {
      problem(
        "below_baseline",
        "note",
        paste0(
          "Part of the curve lies on the exothermic side of the baseline (",
          signif(100 * below, 2),
          "% of the endothermic area). Check the limits."
        )
      )
    }
  )
}

problem <- function(code, effect, message) {
  data.frame(code = code, effect = effect, message = message)
}

no_problems <- function() {
  problem(character(), character(), character())
}

describe_unit <- function(what, unit) {
  if (is.na(unit)) {
    paste0("The ", what, " unit is missing.")
  } else {
    paste0("The ", what, " unit is ", unit, ".")
  }
}
