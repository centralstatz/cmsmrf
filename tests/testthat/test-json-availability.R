test_that("controlled CI has the JSON capability needed by substantive tests", {
  available <- mrf_json_available()
  expect_type(available, "logical")
  expect_length(available, 1L)
  if (identical(Sys.getenv("CI"), "true")) {
    expect_true(available)
  }
})
