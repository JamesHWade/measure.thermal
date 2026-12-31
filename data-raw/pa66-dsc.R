# Build the polyamide 66 example files in inst/extdata.
#
# Source: Krause, B. (2025), Zenodo, https://doi.org/10.5281/zenodo.15845146,
# file PAwithoutCNT.zip, CC BY 4.0. Download and extract it into its own
# directory, then run from the package root:
#
#   Rscript data-raw/pa66-dsc.R <extracted directory>

source_dir <- commandArgs(trailingOnly = TRUE)[[1]]

files <- data.frame(
  source = c("ExpDat_PA66_rein-7.txt", "ExpDat_PA66_rein-5.txt"),
  sha256 = c(
    "58cab7d22c2c3f0a265c925e8f0f780db385fac6ea6197db6bdf88230634a697",
    "4544e71cac3ec662a032e2bfd0afb3556a7f3a7bdb2e7e0149701342a3e9bd20"
  ),
  output = c("pa66-heating.txt", "pa66-cooling.txt")
)

extract <- function(source, sha256, output) {
  path <- file.path(source_dir, source)
  stopifnot(identical(unname(tools::sha256sum(path)), sha256))
  x <- iconv(readLines(path, encoding = "latin1"), "latin1", "UTF-8")

  # The operator line holds a personal email address.
  header <- x[startsWith(x, "#") & !startsWith(x, "##")]
  header <- header[!startsWith(header, "#OPERATOR:")]
  # The export writes the degree sign as a character from another code page.
  columns <- "##Temp./\u00b0C;Time/min;DSC/(mW/mg)"

  rows <- strsplit(x[!startsWith(x, "#") & nzchar(x)], ";", fixed = TRUE)
  stopifnot(all(lengths(rows) == 4))
  temperature <- as.numeric(sub(",", ".", vapply(rows, `[`, "", 1)))
  keep <- temperature >= 150 & temperature <= 290
  body <- vapply(
    rows[keep],
    function(row) paste(trimws(row[1:3]), collapse = ";"),
    ""
  )

  out <- c(header, "", columns, body)
  stopifnot(!any(grepl("@", out, fixed = TRUE)))
  con <- file(file.path("inst", "extdata", output), open = "wb")
  on.exit(close(con))
  writeLines(enc2utf8(out), con, useBytes = TRUE)
}

invisible(Map(extract, files$source, files$sha256, files$output))
