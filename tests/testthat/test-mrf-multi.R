multi_relations <- c(
  "mrf_file", "file_location", "file_npi", "contract_provision",
  "service", "service_drug", "service_code", "charge",
  "charge_modifier", "payer_charge", "modifier", "modifier_payer"
)

multi_example <- function(name) {
  system.file("examples", paste0("hospital-", name, ".json"),
              package = "cmsmrf", mustWork = TRUE)
}

multi_open <- function(path) {
  suppressMessages(DBI::dbConnect(duckdb::duckdb(), dbdir = path,
                                  read_only = TRUE))
}

multi_schema <- function(con) {
  list(
    columns = DBI::dbGetQuery(con, "
      SELECT table_name, column_name, data_type, is_nullable, ordinal_position
      FROM information_schema.columns
      WHERE table_schema = 'main'
      ORDER BY table_name, ordinal_position"),
    constraints = DBI::dbGetQuery(con, "
      SELECT table_name, constraint_type, constraint_text, referenced_table
      FROM duckdb_constraints()
      WHERE schema_name = 'main'
      ORDER BY table_name, constraint_index")
  )
}

multi_rows <- function(con, relation, file_id) {
  DBI::dbGetQuery(con, paste0(
    "SELECT * EXCLUDE(file_id) FROM ", relation,
    " WHERE file_id = ? ORDER BY ALL"), params = list(file_id))
}

test_that("one-file and ordered multi-file databases have invariant schemas and rows", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  basic <- multi_example("basic")
  detailed <- multi_example("detailed")
  outputs <- vapply(seq_len(4), function(i) tempfile(fileext = ".duckdb"),
                    character(1))
  inputs <- list(basic, detailed, c(basic, detailed), c(detailed, basic))
  for (i in seq_along(inputs)) {
    expect_identical(mrf_parse(inputs[[i]], outputs[[i]], quiet = TRUE),
                     normalizePath(outputs[[i]]))
  }
  cons <- lapply(outputs, multi_open)
  on.exit(invisible(lapply(cons, DBI::dbDisconnect)), add = TRUE)
  schema <- lapply(cons, multi_schema)
  expect_true(all(vapply(schema[-1], identical, logical(1), schema[[1]])))
  expect_equal(length(unique(schema[[1]]$columns$table_name)), 16L)
  expect_true(any(schema[[1]]$constraints$constraint_type == "FOREIGN KEY"))
  expect_true(any(schema[[1]]$constraints$constraint_type == "PRIMARY KEY"))

  for (relation in multi_relations) {
    expect_identical(multi_rows(cons[[1]], relation, 1L),
                     multi_rows(cons[[3]], relation, 1L))
    expect_identical(multi_rows(cons[[2]], relation, 1L),
                     multi_rows(cons[[3]], relation, 2L))
    expect_identical(multi_rows(cons[[1]], relation, 1L),
                     multi_rows(cons[[4]], relation, 2L))
    expect_identical(multi_rows(cons[[2]], relation, 1L),
                     multi_rows(cons[[4]], relation, 1L))
  }
  expect_equal(DBI::dbGetQuery(cons[[3]],
    "SELECT count(*) AS n FROM database_metadata")$n, 1)
  inventory <- DBI::dbGetQuery(cons[[3]],
    "SELECT file_id, file_name, status FROM source_file ORDER BY file_id")
  expect_equal(inventory$file_id, 1:2)
  expect_equal(inventory$file_name,
               c("hospital-basic.json", "hospital-detailed.json"))
  expect_equal(inventory$status, rep("success", 2))
  for (file_id in 1:2) {
    summaries <- DBI::dbGetQuery(cons[[3]], "
      SELECT relation_name, row_count FROM file_summary WHERE file_id = ?",
      params = list(file_id))
    expect_setequal(summaries$relation_name, multi_relations)
    expect_equal(nrow(summaries), 12L)
    for (relation in multi_relations) {
      actual <- DBI::dbGetQuery(cons[[3]], paste0(
        "SELECT count(*) AS n FROM ", relation, " WHERE file_id = ?"),
        params = list(file_id))$n[[1L]]
      expect_equal(summaries$row_count[summaries$relation_name == relation],
                   actual)
    }
    findings <- DBI::dbGetQuery(cons[[3]], "
      SELECT diagnostic_id, source_path, message
      FROM diagnostic WHERE file_id = ?", params = list(file_id))
    expect_equal(nrow(findings), 0L)
  }
  expect_equal(DBI::dbGetQuery(cons[[3]], "
    SELECT count(*) AS n FROM service_code c
    LEFT JOIN service s ON c.file_id = s.file_id AND c.service_id = s.service_id
    WHERE s.file_id IS NULL")$n, 0)
  expect_equal(DBI::dbGetQuery(cons[[3]], "
    SELECT count(*) AS n FROM payer_charge p
    LEFT JOIN charge c ON p.file_id = c.file_id
      AND p.service_id = c.service_id AND p.charge_id = c.charge_id
    WHERE c.file_id IS NULL")$n, 0)
})

test_that("repeated paths remain separate attempted occurrences", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  source <- multi_example("basic")
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(c(source, source), output, quiet = TRUE)
  con <- multi_open(output)
  on.exit(DBI::dbDisconnect(con))
  inventory <- DBI::dbGetQuery(con,
    "SELECT file_id, file_name, status FROM source_file ORDER BY file_id")
  expect_equal(inventory$file_id, 1:2)
  expect_equal(inventory$file_name, rep("hospital-basic.json", 2))
  expect_equal(inventory$status, rep("success", 2))
  expect_identical(multi_rows(con, "service", 1L),
                   multi_rows(con, "service", 2L))
  expect_equal(DBI::dbGetQuery(con,
    "SELECT count(*) AS n FROM file_summary")$n, 24)
})

test_that("mixed file failures roll back only that file and later files continue", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  bad_structure <- tempfile(fileext = ".json")
  writeLines(paste0(
    '{"hospital_name":"Broken Fixture","last_updated_on":"2026-11-15",',
    '"version":"3.0.0","location_name":["X"],',
    '"hospital_address":["Y"],"type_2_npi":["1999999992"],',
    '"standard_charge_information":[{"description":"X",',
    '"code_information":"not an array",',
    '"standard_charges":[{"setting":"outpatient","gross_charge":1.0}]}]}'
  ), bad_structure)
  recovered <- tempfile(fileext = ".json")
  content <- readLines(multi_example("detailed"), warn = FALSE)
  content <- sub('"unit": 1,', '"unit": "bad-unit",', content)
  writeLines(content, recovered)
  missing <- tempfile(fileext = ".json")
  paths <- c(
    multi_example("basic"),
    test_path("fixtures", "malformed-json.json"),
    test_path("fixtures", "unsupported-declared-version.json"),
    missing, bad_structure, recovered
  )
  output <- tempfile(fileext = ".duckdb")
  expect_identical(mrf_parse(paths, output, quiet = TRUE),
                   normalizePath(output))
  con <- multi_open(output)
  on.exit(DBI::dbDisconnect(con))
  inventory <- DBI::dbGetQuery(con, "
    SELECT file_id, file_name, file_size_bytes, status
    FROM source_file ORDER BY file_id")
  expect_equal(inventory$file_id, 1:6)
  expect_equal(inventory$status,
               c("success", "failed", "failed", "failed", "failed", "success"))
  expect_equal(inventory$file_name[[4L]], basename(missing))
  expect_true(is.na(inventory$file_size_bytes[[4L]]))
  expect_equal(DBI::dbGetQuery(con,
    "SELECT count(*) AS n FROM database_metadata")$n, 1)
  for (relation in multi_relations) {
    expect_equal(DBI::dbGetQuery(con, paste0(
      "SELECT count(*) AS n FROM ", relation,
      " WHERE file_id IN (2, 3, 4, 5)"))$n, 0)
  }
  expect_equal(DBI::dbGetQuery(con, "
    SELECT file_id, count(*) AS n FROM file_summary
    GROUP BY file_id ORDER BY file_id")$file_id, c(1L, 6L))
  expect_equal(DBI::dbGetQuery(con, "
    SELECT file_id, count(*) AS n FROM file_summary
    GROUP BY file_id ORDER BY file_id")$n, c(12, 12))
  expect_equal(DBI::dbGetQuery(con, "
    SELECT count(*) AS n FROM service WHERE file_id = 1")$n, 2)
  expect_equal(DBI::dbGetQuery(con, "
    SELECT count(*) AS n FROM service WHERE file_id = 6")$n, 4)
  expect_true(is.na(DBI::dbGetQuery(con, "
    SELECT drug_unit FROM service_drug WHERE file_id = 6")$drug_unit))
  findings <- DBI::dbGetQuery(con, "
    SELECT file_id, diagnostic_id, source_path, message
    FROM diagnostic ORDER BY file_id, diagnostic_id")
  expect_equal(findings$diagnostic_id[findings$file_id == 6L], 1L)
  expect_match(findings$source_path[findings$file_id == 6L][[1L]],
               "drug_information.unit", fixed = TRUE)
  expect_true(all(vapply(2:5, function(id) {
    one <- findings[findings$file_id == id, ]
    nrow(one) == 1L && one$diagnostic_id[[1L]] == 1L &&
      grepl("Extraction failed", one$message[[1L]], fixed = TRUE)
  }, logical(1))))
  expect_false(any(grepl(dirname(paths[[2L]]),
                         findings$message, fixed = TRUE)))
})

test_that("all failed inputs still produce an inspectable completed database", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  bad <- test_path("fixtures", "malformed-json.json")
  missing <- tempfile(fileext = ".json")
  output <- tempfile(fileext = ".duckdb")
  expect_identical(mrf_parse(c(bad, missing), output, quiet = TRUE),
                   normalizePath(output))
  con <- multi_open(output)
  on.exit(DBI::dbDisconnect(con))
  expect_equal(DBI::dbGetQuery(con,
    "SELECT status FROM source_file ORDER BY file_id")$status,
    rep("failed", 2))
  expect_equal(DBI::dbGetQuery(con,
    "SELECT count(*) AS n FROM database_metadata")$n, 1)
  expect_equal(DBI::dbGetQuery(con,
    "SELECT count(*) AS n FROM file_summary")$n, 0)
  expect_equal(DBI::dbGetQuery(con,
    "SELECT diagnostic_id FROM diagnostic ORDER BY file_id")$diagnostic_id,
    c(1L, 1L))
  single <- tempfile(fileext = ".duckdb")
  expect_identical(mrf_parse(bad, single, quiet = TRUE),
                   normalizePath(single))
})

test_that("multi-file feedback is suppressible", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  basic <- multi_example("basic")
  missing <- tempfile(fileext = ".json")
  path <- c(basic, missing, basic)
  output <- tempfile(fileext = ".duckdb")
  messages <- character()
  withCallingHandlers(mrf_parse(path, output), message = function(m) {
    messages <<- c(messages, conditionMessage(m))
    invokeRestart("muffleMessage")
  })
  expect_true(any(grepl("Extracting 3 source files to", messages, fixed = TRUE)))
  expect_true(any(grepl("[2/3]", messages, fixed = TRUE)))
  expect_true(any(grepl("Finished: 2 successful, 1 failed", messages,
                        fixed = TRUE)))
  quiet_output <- tempfile(fileext = ".duckdb")
  expect_silent(mrf_parse(path, quiet_output, quiet = TRUE))
  first <- multi_open(output)
  second <- multi_open(quiet_output)
  on.exit({DBI::dbDisconnect(first); DBI::dbDisconnect(second)})
  expect_identical(DBI::dbGetQuery(first,
    "SELECT status FROM source_file ORDER BY file_id"),
    DBI::dbGetQuery(second,
      "SELECT status FROM source_file ORDER BY file_id"))
})

test_that("multi-file input arguments are validated before reading JSON", {
  basic <- multi_example("basic")
  expect_error(mrf_parse(character(), tempfile(fileext = ".duckdb")),
               "nonempty character vector")
  expect_error(mrf_parse(c(basic, NA_character_),
                         tempfile(fileext = ".duckdb")),
               "nonempty character vector")
})
