codes <- function(melt) melt$diagnostics$code

test_that("measured polyamide 66 melts at the published peak temperature", {
  segment <- measure_dsc_segment(
    read_pa66("pa66-heating.txt"),
    exotherm = "down",
    rate = 10
  )
  event <- tidy(measure_dsc_melt(segment, from = 230, to = 275))

  # Krause et al. 2019, doi:10.3390/polym11010122, Figure S3: 264.1 degrees.
  # The paper does not give its limits for the pure polymer, and its enthalpy
  # (85.0 J/g) is not reproduced here, so this test does not check it.
  expect_equal(event$status, "reported")
  expect_lt(abs(event$peak_temperature - 264.1), 0.1)
  expect_equal(event$sample_id, "PA66")
  expect_equal(event$injection_id, "run-1")
})

test_that("a measured cooling segment reports no melting event", {
  segment <- measure_dsc_segment(
    read_pa66("pa66-cooling.txt"),
    exotherm = "down"
  )
  melt <- measure_dsc_melt(segment, from = 200, to = 250)

  expect_equal(melt$event$status, "not_reported")
  expect_equal(melt$event$peak_temperature, NA_real_)
  expect_equal(melt$event$enthalpy_j_g, NA_real_)
  expect_equal(codes(melt), "cooling_segment")
})

test_that("negating the measured signal and its convention changes nothing", {
  down <- read_pa66("pa66-heating.txt")
  up <- down
  up$curves$.measures[[2]]$value <- -up$curves$.measures[[2]]$value

  result <- function(record, exotherm) {
    measure_dsc_melt(measure_dsc_segment(record, exotherm = exotherm), 230, 275)
  }
  expect_identical(result(up, "up")$event, result(down, "down")$event)
  expect_identical(
    result(up, "up")$curve$endotherm,
    result(down, "down")$curve$endotherm
  )

  wrong <- result(up, "down")
  expect_equal(wrong$event$status, "not_reported")
  expect_equal(codes(wrong), "not_endothermic")
})

test_that("a constructed triangle gives its exact area and apex", {
  segment <- measure_dsc_segment(triangle(), exotherm = "down")
  melt <- measure_dsc_melt(segment, from = 120, to = 180)

  expect_equal(melt$event$enthalpy_j_g, 100)
  expect_equal(melt$event$peak_temperature, 150)
  expect_equal(melt$event$basis, "time")
  expect_equal(melt$event$duration_s, 600)
  expect_equal(melt$event$n_points, 601)
  expect_equal(nrow(melt$diagnostics), 0)
  expect_equal(max(melt$curve$endotherm, na.rm = TRUE), 1)
  # The curve keeps the whole segment, with a baseline only between the limits.
  expect_equal(nrow(melt$curve), 1001)
  expect_equal(range(which(!is.na(melt$curve$baseline))), c(201, 801))
})

test_that("time and power units convert to the same enthalpy", {
  enthalpy <- function(time_scale, power_scale, time_unit, power_unit, mass) {
    time <- 0:1000
    signal <- pmax(0, 1 - abs(time - 500) / 100) * power_scale
    record <- dsc_record(
      time * time_scale,
      100 + time / 10,
      signal,
      time_unit = time_unit,
      heat_flow_unit = power_unit
    )
    segment <- measure_dsc_segment(
      record,
      exotherm = "down",
      sample_mass_mg = mass
    )
    measure_dsc_melt(segment, 120, 180)$event$enthalpy_j_g
  }

  expect_equal(enthalpy(1 / 60, 1, "min", "W/g", NULL), 100)
  expect_equal(enthalpy(1 / 3600, 1, "h", "mW/mg", NULL), 100)
  # A mass must not be divided out twice.
  expect_equal(enthalpy(1, 1, "s", "mW/mg", 5), 100)
  expect_equal(enthalpy(1, 5, "s", "mW", 5), 100)
  expect_equal(enthalpy(1, 5e-3, "s", "W", 5), 100)
  expect_equal(enthalpy(1, 5e3, "s", "\u00b5W", 5), 100)
  expect_equal(enthalpy(1, 5e3, "s", "\u03bcW", 5), 100)
})

test_that("missing conversion metadata withholds only the enthalpy", {
  measured <- function(..., mass = NULL) {
    segment <- measure_dsc_segment(
      triangle(...),
      exotherm = "down",
      sample_mass_mg = mass
    )
    measure_dsc_melt(segment, 120, 180)
  }
  expect_withheld <- function(melt, code) {
    expect_equal(melt$event$status, "temperature_only")
    expect_equal(melt$event$peak_temperature, 150)
    expect_equal(melt$event$enthalpy_j_g, NA_real_)
    expect_equal(melt$event$basis, NA_character_)
    expect_equal(codes(melt), code)
  }

  expect_withheld(measured(heat_flow_unit = "mW"), "mass_missing")
  expect_withheld(measured(heat_flow_unit = NA_character_), "heat_flow_unit")
  expect_withheld(
    measured(heat_flow_unit = "uV/mg", mass = 5),
    "heat_flow_unit"
  )
  expect_withheld(measured(time_unit = NA_character_), "time_unit")
  expect_withheld(measured(time_unit = "scan"), "time_unit")
  expect_withheld(
    measured(time_unit = NA_character_, heat_flow_unit = "mW"),
    c("mass_missing", "time_unit")
  )
})

test_that("without time, the enthalpy needs a rate and says so", {
  temperature <- seq(100, 200, by = 0.1)
  heat_flow <- pmax(0, 1 - abs(temperature - 150) / 10)
  record <- dsc_record(NULL, temperature, heat_flow)
  melt <- function(...) {
    segment <- measure_dsc_segment(
      record,
      temperature = NULL,
      exotherm = "down",
      ...
    )
    measure_dsc_melt(segment, 120, 180)
  }

  # 10 K W/g at 6 K/min is 100 J/g.
  with_rate <- melt(direction = "heating", rate = 6)
  expect_equal(with_rate$event$enthalpy_j_g, 100)
  expect_equal(with_rate$event$basis, "heating_rate")
  expect_equal(with_rate$event$duration_s, NA_real_)
  expect_equal(codes(with_rate), "heating_rate_basis")

  without_rate <- melt(direction = "heating")
  expect_equal(without_rate$event$status, "temperature_only")
  expect_equal(without_rate$event$peak_temperature, 150)
  expect_equal(codes(without_rate), "rate_missing")

  # Row order alone does not show that the sample was heated.
  undeclared <- melt(rate = 6)
  expect_equal(undeclared$event$status, "not_reported")
  expect_equal(codes(undeclared), "direction_unknown")
})

test_that("a missing sign convention reports no event", {
  melt <- measure_dsc_melt(measure_dsc_segment(triangle()), 120, 180)
  expect_equal(melt$event$status, "not_reported")
  expect_equal(codes(melt), "exotherm_unknown")
  expect_true(all(is.na(melt$curve$baseline)))
})

test_that("a gap between the limits reports no event, and a gap outside is kept", {
  with_gap <- function(row) {
    record <- triangle()
    record$curves$.measures[[2]]$value[row] <- NA
    segment <- measure_dsc_segment(record, exotherm = "down")
    measure_dsc_melt(segment, 120, 180)
  }

  inside <- with_gap(500)
  expect_equal(inside$event$status, "not_reported")
  expect_equal(codes(inside), "missing_values")

  outside <- with_gap(10)
  expect_equal(outside$event$enthalpy_j_g, 100)
  expect_equal(outside$curve$heat_flow[10], NA_real_)
})

test_that("a curve that crosses its baseline is flagged", {
  segment <- measure_dsc_segment(triangle(), exotherm = "down")
  # The lower limit sits on the side of the peak.
  melt <- measure_dsc_melt(segment, from = 142, to = 180)
  expect_equal(melt$event$status, "reported")
  expect_equal(codes(melt), "below_baseline")
})

test_that("a repeated maximum gives the middle temperature", {
  time <- 0:100
  heat_flow <- pmin(pmax(0, 30 - abs(time - 50)), 25)
  segment <- measure_dsc_segment(
    dsc_record(time, 100 + time, heat_flow),
    exotherm = "down"
  )
  melt <- measure_dsc_melt(segment, 110, 190)
  expect_equal(melt$event$peak_temperature, 150)
  expect_equal(nrow(melt$diagnostics), 0)
})

test_that("equal separate peaks report one apex, not the valley between them", {
  time <- 0:100
  heat_flow <- pmax(0, 10 - abs(time - 30)) + pmax(0, 10 - abs(time - 70))
  segment <- measure_dsc_segment(
    dsc_record(time, 100 + time, heat_flow),
    exotherm = "down"
  )
  melt <- measure_dsc_melt(segment, 110, 190)

  expect_equal(melt$event$status, "reported")
  expect_equal(melt$event$peak_temperature, 130)
  expect_equal(codes(melt), "repeated_maximum")
  expect_match(melt$diagnostics$message, "130.00 to 170.00", fixed = TRUE)
})

test_that("limits are checked against the segment", {
  segment <- measure_dsc_segment(triangle(), exotherm = "down")
  expect_snapshot(error = TRUE, {
    measure_dsc_melt(triangle(), 120, 180)
    measure_dsc_melt(segment, 180, 120)
    measure_dsc_melt(segment, 90, 180)
    measure_dsc_melt(segment, 150, 150.1)
  })
})

test_that("results print with the reasons for anything withheld", {
  expect_snapshot({
    measure_dsc_melt(
      measure_dsc_segment(triangle(), exotherm = "down"),
      120,
      180
    )
    measure_dsc_melt(
      measure_dsc_segment(triangle(heat_flow_unit = "mW"), exotherm = "down"),
      120,
      180
    )
    measure_dsc_melt(measure_dsc_segment(triangle()), 120, 180)
  })
})

test_that("the plot shades only a reported event", {
  layers <- function(plot) {
    vapply(plot$layers, function(layer) class(layer$geom)[1], "")
  }
  reported <- autoplot(measure_dsc_melt(
    measure_dsc_segment(triangle(), exotherm = "down"),
    120,
    180
  ))
  expect_true("GeomPolygon" %in% layers(reported))
  expect_equal(
    reported$labels$y,
    "Heat flow (W/g), exotherm down"
  )

  cooling <- autoplot(measure_dsc_melt(
    measure_dsc_segment(read_pa66("pa66-cooling.txt"), exotherm = "down"),
    200,
    250
  ))
  expect_false("GeomPolygon" %in% layers(cooling))
  expect_equal(cooling$labels$title, "No melting event reported")

  unsigned <- autoplot(
    measure_dsc_melt(measure_dsc_segment(triangle()), 120, 180)
  )
  expect_true("GeomVline" %in% layers(unsigned))
})
