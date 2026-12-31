test_that("loading the package registers one thermal analysis pack", {
  packs <- measure::measure_packs()
  pack <- packs[packs$name == "measure.thermal", ]

  expect_equal(nrow(pack), 1)
  expect_equal(pack$technique, "Thermal analysis")
})

test_that("loading the package again keeps a single registration", {
  .onLoad(NULL, "measure.thermal")

  expect_equal(sum(measure::measure_packs()$name == "measure.thermal"), 1)
})
