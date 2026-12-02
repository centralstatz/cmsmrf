provenance_basic <- function() {
  system.file("examples", "hospital-basic.json", package = "cmsmrf",
              mustWork = TRUE)
}

provenance_open <- function(path) {
  suppressMessages(DBI::dbConnect(duckdb::duckdb(), dbdir = path,
                                  read_only = TRUE))
}

test_that("repeated source attempts keep separate identities and provenance", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  basic <- provenance_basic()
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(c(basic, basic), output, quiet = TRUE)
  con <- provenance_open(output)
  on.exit(DBI::dbDisconnect(con))

  inventory <- DBI::dbGetQuery(con, "
    SELECT file_id, file_name, sha256, status FROM source_file ORDER BY file_id")
  expect_equal(inventory$file_id, 1:2)
  expect_equal(inventory$file_name, rep(basename(basic), 2))
  expect_equal(inventory$status, rep("success", 2))
  expect_true(all(grepl("^[0-9a-f]{64}$", inventory$sha256)))
  expect_equal(DBI::dbGetQuery(con,
    "SELECT file_id FROM mrf_file ORDER BY file_id")$file_id, 1:2)
  expect_equal(DBI::dbGetQuery(con, "
    SELECT file_id, count(*) AS n FROM service GROUP BY file_id
    ORDER BY file_id")$n, rep(2, 2))
  expect_equal(DBI::dbGetQuery(con, "
    SELECT file_id, count(*) AS n FROM file_summary GROUP BY file_id
    ORDER BY file_id")$n, rep(12, 2))
})

test_that("readable failed sources keep fingerprints and missing sources do not", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  malformed <- test_path("fixtures", "malformed-json.json")
  unsupported <- test_path("fixtures", "unsupported-declared-version.json")
  missing <- tempfile(fileext = ".json")
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(c(malformed, unsupported, missing, provenance_basic()),
            output, quiet = TRUE)
  con <- provenance_open(output)
  on.exit(DBI::dbDisconnect(con))

  inventory <- DBI::dbGetQuery(con, "
    SELECT file_id, file_name, sha256, status
    FROM source_file ORDER BY file_id")
  expect_equal(inventory$file_id, 1:4)
  expect_equal(inventory$status, c("failed", "failed", "failed", "success"))
  expect_equal(inventory$file_name,
               basename(c(malformed, unsupported, missing, provenance_basic())))
  expect_true(all(grepl("^[0-9a-f]{64}$", inventory$sha256[c(1, 2, 4)])))
  expect_true(is.na(inventory$sha256[[3L]]))
  expect_equal(DBI::dbGetQuery(con,
    "SELECT count(*) AS n FROM database_metadata")$n, 1)
  expect_equal(DBI::dbGetQuery(con,
    "SELECT file_id FROM mrf_file ORDER BY file_id")$file_id, 4L)
  expect_equal(DBI::dbGetQuery(con,
    "SELECT file_id FROM file_summary ORDER BY file_id")$file_id,
    rep(4L, 12))
  findings <- DBI::dbGetQuery(con, "
    SELECT file_id, diagnostic_id, message FROM diagnostic
    ORDER BY file_id, diagnostic_id")
  expect_equal(findings$file_id, 1:3)
  expect_equal(findings$diagnostic_id, rep(1L, 3))
  expect_true(all(grepl("Extraction failed", findings$message, fixed = TRUE)))
  expect_false(any(grepl("fingerprint", findings$message, fixed = TRUE)))
})

test_that("an isolated unavailable fingerprint does not block extraction", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  testthat::local_mocked_bindings(
    mrf_file_sha256 = function(path) NA_character_
  )
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(provenance_basic(), output, quiet = TRUE)
  con <- provenance_open(output)
  on.exit(DBI::dbDisconnect(con))
  inventory <- DBI::dbGetQuery(con, "SELECT sha256, status FROM source_file")
  expect_true(is.na(inventory$sha256))
  expect_equal(inventory$status, "success")
  expect_equal(DBI::dbGetQuery(con,
    "SELECT count(*) AS n FROM mrf_file")$n, 1)
  expect_equal(DBI::dbGetQuery(con,
    "SELECT count(*) AS n FROM file_summary")$n, 12)
  finding <- DBI::dbGetQuery(con, "
    SELECT file_id, diagnostic_id, source_path, message FROM diagnostic")
  expect_equal(finding$file_id, 1L)
  expect_equal(finding$diagnostic_id, 1L)
  expect_true(is.na(finding$source_path))
  expect_match(finding$message, "SHA-256 fingerprint was unavailable")
})
