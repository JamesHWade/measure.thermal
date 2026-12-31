# Compare measure_dsc_melt() with six evaluations made in TA TRIOS.
#
#   Rscript tools/qualify-dsc-melt.R <new directory for the downloads>
#
# The traces are teaching data from https://github.com/CHM343/Calorimetry. That
# repository has no license, so the files are not in this package. This script
# fetches them at a fixed commit and checks each SHA-256 digest before reading.
#
# tools/dsc-melt-reference.csv holds the limits, enthalpy and peak temperature
# that the operator's analysis stored in the matching .tri file, whose digest is
# `analysis_sha256`. The protocol and tolerances were fixed before the comparison:
# https://github.com/JamesHWade/measure/issues/204#issuecomment-8262079800

directory <- commandArgs(trailingOnly = TRUE)
if (length(directory) != 1 || dir.exists(directory)) {
  stop("Give one directory that does not exist yet.")
}
dir.create(directory, recursive = TRUE)

library(measure.thermal)

commit <- "d07c6f6bdf74799da6118e35b644fa995c45d752"
base <- "https://raw.githubusercontent.com/CHM343/Calorimetry"
temperature_tolerance <- 0.05

# The first [step] of a TRIOS text export: four header lines, then tab-separated
# time, temperature and heat flow. Printed times are rounded to 0.01 min, so time
# is rebuilt from the 0.1 s sampling interval in the file header. The core reader
# rejects the repeated times. Replace this function when core reads TRIOS files
# (https://github.com/JamesHWade/measure/issues/58).
read_first_step <- function(path, sample_id) {
  lines <- sub("\r$", "", readLines(path, encoding = "UTF-8", warn = FALSE))
  steps <- c(which(lines == "[step]"), length(lines) + 1)
  rows <- strsplit(lines[(steps[1] + 4):(steps[2] - 1)], "\t", fixed = TRUE)
  rows <- vapply(rows[lengths(rows) == 3], as.numeric, numeric(3))
  stopifnot(!anyNA(rows))
  time <- (seq_len(ncol(rows)) - 1) * 0.1
  stopifnot(max(abs(time - rows[1, ] * 60)) < 0.5)

  measure::measure_record(
    samples = data.frame(sample_id = sample_id),
    injections = data.frame(injection_id = sample_id, sample_id = sample_id),
    channels = data.frame(channel_id = c("temperature", "heat_flow")),
    curves = tibble::tibble(
      curve_id = c("temperature", "heat_flow"),
      injection_id = sample_id,
      channel_id = curve_id,
      axis_name = "time",
      axis_unit = "s",
      value_unit = c("\u00b0C", "W/g"),
      .measures = list(
        measure::new_measure_tbl(time, rows[2, ]),
        measure::new_measure_tbl(time, rows[3, ])
      )
    )
  )
}

evaluate <- function(reference) {
  name <- paste0(reference$file, ".txt")
  path <- file.path(directory, name)
  url <- paste(base, commit, "Data", name, sep = "/")
  utils::download.file(url, path, mode = "wb", quiet = TRUE)
  if (!identical(unname(tools::sha256sum(path)), reference$sha256)) {
    stop(name, " does not have the expected SHA-256 digest.")
  }
  record <- read_first_step(path, reference$file)
  segment <- measure_dsc_segment(record, exotherm = "down")
  event <- tidy(measure_dsc_melt(segment, reference$from, reference$to))
  data.frame(
    file = reference$file,
    enthalpy = event$enthalpy_j_g,
    enthalpy_difference = event$enthalpy_j_g - reference$enthalpy_j_g,
    enthalpy_tolerance = reference$enthalpy_tolerance,
    peak = event$peak_temperature,
    peak_difference = event$peak_temperature - reference$peak_temperature
  )
}

references <- read.csv(file.path("tools", "dsc-melt-reference.csv"))
result <- do.call(
  rbind,
  lapply(split(references, seq_len(nrow(references))), evaluate)
)
# The small allowance is for floating-point error in differences of 0.05.
result$pass <- abs(result$enthalpy_difference) <= result$enthalpy_tolerance &
  abs(result$peak_difference) <= temperature_tolerance + 1e-9

options(width = 120)
print(result, digits = 5, row.names = FALSE)
if (!isTRUE(all(result$pass))) {
  stop("At least one trace is outside its tolerance.")
}
cat("All", nrow(result), "traces are within tolerance.\n")
