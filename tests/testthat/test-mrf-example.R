test_that("bundled examples have a predictable installed-file interface", {
  result <- withVisible(mrf_example())
  expect_true(result$visible)
  paths <- result$value
  expect_type(paths, "character")
  expect_identical(names(paths), c("basic", "detailed"))
  expect_length(paths, 2L)
  expect_true(all(file.exists(paths)))
  expect_true(all(file.access(paths, 4L) == 0L))
  expect_identical(basename(paths),
                   c("hospital-basic.json", "hospital-detailed.json"))

  for (name in names(paths)) {
    selected <- withVisible(mrf_example(name))
    expect_true(selected$visible)
    expect_identical(selected$value, paths[name])
  }
})

test_that("example selection rejects unsupported and inappropriate names", {
  for (name in list("other", "Basic", "bas", character(), c("basic", "detailed"),
                    NA_character_, 1L, TRUE)) {
    expect_error(mrf_example(name), "basic.*detailed", fixed = FALSE)
  }
})

test_that("example paths compose with inspection and multi-file extraction", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  paths <- mrf_example()
  expect_equal(mrf_inspect(mrf_example("basic"))$service_count, 2L)
  expect_equal(mrf_inspect(mrf_example("detailed"))$service_count, 4L)

  database <- tempfile(fileext = ".duckdb")
  result <- withVisible(mrf_parse(paths, database, quiet = TRUE))
  expect_false(result$visible)
  expect_identical(result$value, normalizePath(database))
  con <- DBI::dbConnect(duckdb::duckdb(), dbdir = database, read_only = TRUE)
  on.exit({
    DBI::dbDisconnect(con)
    unlink(database)
  })
  counts <- DBI::dbGetQuery(con, paste(
    "SELECT file_id, count(*) AS n FROM service GROUP BY file_id ORDER BY file_id"
  ))
  expect_equal(as.numeric(counts$n), c(2, 4))
  outcomes <- DBI::dbGetQuery(con,
    "SELECT file_id, status FROM source_file ORDER BY file_id")
  expect_equal(outcomes$file_id, c(1L, 2L))
  expect_equal(outcomes$status, c("success", "success"))
})
