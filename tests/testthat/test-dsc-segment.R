test_that("a cooling segment listed backward is recognized as cooling", {
  record <- read_pa66("pa66-cooling.txt")
  listed <- record$curves$.measures[[1]]
  # Temperature rises down the file while time runs backward.
  expect_gt(listed$value[nrow(listed)], listed$value[1])
  expect_lt(listed$location[nrow(listed)], listed$location[1])

  segment <- measure_dsc_segment(record, exotherm = "down", rate = 10)

  expect_equal(segment$direction, "cooling")
  expect_false(is.unsorted(segment$data$time))
  expect_gt(
    segment$data$temperature[1],
    segment$data$temperature[nrow(segment$data)]
  )
})

test_that("a declared direction must agree with the time axis", {
  expect_snapshot(
    error = TRUE,
    measure_dsc_segment(triangle(), direction = "cooling")
  )
})

test_that("a record holding a heating and a cooling ramp is rejected", {
  time <- 0:200
  record <- dsc_record(time, 150 - abs(time - 100) / 2, rep(0, 201))
  expect_snapshot(error = TRUE, measure_dsc_segment(record))
})

test_that("a small step back in temperature stays in one segment", {
  time <- 0:200
  temperature <- 200 - time / 2 + ifelse(time < 5, 0.7 * time, 0)
  expect_gt(max(diff(temperature)), 0)
  segment <- measure_dsc_segment(dsc_record(time, temperature, rep(0, 201)))
  expect_equal(segment$direction, "cooling")
})

test_that("an isothermal hold is rejected", {
  record <- dsc_record(0:100, 150 + sin(0:100) / 10, rep(0, 101))
  expect_error(measure_dsc_segment(record), "not a heating or cooling segment")
})

test_that("a time unit that contradicts the rate is an error", {
  expect_snapshot(
    error = TRUE,
    measure_dsc_segment(triangle(time_unit = "min"), rate = 6)
  )
  expect_equal(measure_dsc_segment(triangle(), rate = 6)$rate, 6)
})

test_that("temperature needs a supported unit and no gaps", {
  expect_snapshot(error = TRUE, {
    measure_dsc_segment(triangle(temperature_unit = NA_character_))
    measure_dsc_segment(triangle(temperature_unit = "\u00b0F"))
  })
  record <- dsc_record(1:5, c(100, NA, 120, 130, 140), rep(0, 5))
  expect_error(measure_dsc_segment(record), "1 missing value")
})

test_that("the axis must match the temperature argument", {
  expect_snapshot(error = TRUE, {
    measure_dsc_segment(triangle(), temperature = NULL)
    measure_dsc_segment(triangle(time_unit = "\u00b0C"))
  })
})

test_that("a run must be chosen when a record holds several", {
  one <- triangle()
  curves <- one$curves[c(1, 2, 1, 2), ]
  curves$curve_id <- paste0("curve-", 1:4)
  curves$injection_id <- rep(c("run-1", "run-2"), each = 2)
  record <- measure::measure_record(
    samples = one$samples,
    injections = data.frame(
      injection_id = c("run-1", "run-2"),
      sample_id = "sample-1"
    ),
    channels = one$channels,
    curves = curves
  )

  expect_error(measure_dsc_segment(record), "holds 2 injections")
  expect_error(
    measure_dsc_segment(record, injection_id = "run-3"),
    "no injection"
  )
  expect_equal(
    measure_dsc_segment(record, injection_id = "run-2")$injection_id,
    "run-2"
  )
})

test_that("arguments are checked", {
  expect_snapshot(error = TRUE, {
    measure_dsc_segment(data.frame())
    measure_dsc_segment(triangle(), heat_flow = "dsc")
    measure_dsc_segment(triangle(), exotherm = "sideways")
    measure_dsc_segment(triangle(), sample_mass_mg = 0)
    measure_dsc_segment(triangle(), rate = -10)
  })
})

test_that("a segment prints its declarations", {
  expect_snapshot({
    measure_dsc_segment(triangle(), exotherm = "up")
    measure_dsc_segment(
      dsc_record(NULL, 100:200, rep(0, 101), heat_flow_unit = NA_character_),
      temperature = NULL
    )
  })
})
