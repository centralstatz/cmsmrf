provenance_basic <- function() {
  system.file("examples", "hospital-basic.json", package = "cmsmrf",
              mustWork = TRUE)
}

provenance_open <- function(path) {
  suppressMessages(DBI::dbConnect(duckdb::duckdb(), dbdir = path,
                                  read_only = TRUE))
}

test_that("SHA-256 identifies supplied bytes without identifying records", {
  basic <- provenance_basic()
  changed <- tempfile(fileext = ".json")
  writeLines(c(readLines(basic, warn = FALSE), ""), changed)
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(c(basic, changed, basic), output, quiet = TRUE)
  con <- provenance_open(output)
  on.exit(DBI::dbDisconnect(con))

  inventory <- DBI::dbGetQuery(con, "
    SELECT file_id, sha256, status FROM source_file ORDER BY file_id")
  expect_equal(inventory$file_id, 1:3)
  expect_equal(inventory$status, rep("success", 3))
  # Independently established with `shasum -a 256` over the bundled file.
  expect_equal(inventory$sha256[[1L]],
    "083702e24e50b2c2bd262153c1a744a96f37b5c9e62e913af2ad88bbd00ef41a")
  expect_identical(inventory$sha256[[1L]], inventory$sha256[[3L]])
  expect_false(identical(inventory$sha256[[1L]], inventory$sha256[[2L]]))
  expect_true(all(grepl("^[0-9a-f]{64}$", inventory$sha256)))
  expect_equal(DBI::dbGetQuery(con,
    "SELECT count(*) AS n FROM database_metadata")$n, 1)
  expect_equal(DBI::dbGetQuery(con, "
    SELECT file_id, count(*) AS n FROM file_summary GROUP BY file_id
    ORDER BY file_id")$n, rep(12, 3))
  expect_equal(DBI::dbGetQuery(con,
    "SELECT count(*) AS n FROM diagnostic")$n, 0)

  # Added JSON whitespace changes bytes, but not the source-derived model.
  relations <- c("mrf_file", "file_location", "file_npi",
                 "contract_provision", "service", "service_drug",
                 "service_code", "charge", "charge_modifier",
                 "payer_charge", "modifier", "modifier_payer")
  for (relation in relations) {
    rows <- function(file_id) DBI::dbGetQuery(con, paste0(
      "SELECT * EXCLUDE(file_id) FROM ", relation,
      " WHERE file_id = ? ORDER BY ALL"), params = list(file_id))
    expect_identical(rows(1L), rows(2L))
    expect_identical(rows(1L), rows(3L))
  }
})

test_that("readable failed sources keep fingerprints and missing sources do not", {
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
