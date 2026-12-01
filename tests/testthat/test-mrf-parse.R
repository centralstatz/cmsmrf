source_relations <- c(
  "mrf_file", "file_location", "file_npi", "contract_provision",
  "service", "service_drug", "service_code", "charge",
  "charge_modifier", "payer_charge", "modifier", "modifier_payer"
)

example_path <- function(name) {
  system.file("examples", paste0("hospital-", name, ".json"),
              package = "cmsmrf", mustWork = TRUE)
}

open_result <- function(path) {
  DBI::dbConnect(duckdb::duckdb(), dbdir = path, read_only = TRUE)
}

test_that("both examples produce persistent core rows and honest summaries", {
  expected <- list(basic = c(1L, 2L, 2L, 2L, 2L),
                   detailed = c(1L, 4L, 7L, 5L, 7L))
  for (name in names(expected)) {
    output <- tempfile(fileext = ".duckdb")
    result <- mrf_parse(example_path(name), output, quiet = TRUE)
    expect_identical(result, normalizePath(output))
    con <- open_result(output)
    expect_setequal(DBI::dbListTables(con),
                    c(source_relations, "database_metadata", "source_file",
                      "file_summary", "diagnostic"))
    counts <- vapply(source_relations, function(relation) {
      DBI::dbGetQuery(con, paste0("SELECT count(*) AS n FROM ", relation))$n[[1L]]
    }, numeric(1))
    expect_equal(unname(counts[c("mrf_file", "service", "service_code",
                                 "charge", "payer_charge")]),
                 as.numeric(expected[[name]]))
    expect_true(all(counts[c("file_location", "file_npi", "contract_provision",
                             "service_drug", "charge_modifier", "modifier",
                             "modifier_payer")] == 0))
    summary <- DBI::dbGetQuery(con, "SELECT relation_name, row_count FROM file_summary")
    expect_setequal(summary$relation_name, source_relations)
    expect_equal(setNames(as.numeric(summary$row_count), summary$relation_name)[source_relations],
                 counts[source_relations])
    expect_equal(DBI::dbGetQuery(con, "SELECT file_id, status, file_name FROM source_file")$file_id, 1)
    expect_equal(DBI::dbGetQuery(con, "SELECT status FROM source_file")$status, "success")
    expect_equal(DBI::dbGetQuery(con, "SELECT count(*) AS n FROM database_metadata")$n, 1)
    findings <- DBI::dbGetQuery(con, "SELECT source_path, message FROM diagnostic")
    expect_equal(nrow(findings), 1L)
    expect_true(is.na(findings$source_path))
    expect_match(findings$message, "not yet extracted")
    expect_true(is.na(DBI::dbGetQuery(con, "SELECT sha256 FROM source_file")$sha256))
    DBI::dbDisconnect(con)
  }
})

test_that("detailed source positions, sibling arrays, and price forms survive", {
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(example_path("detailed"), output, quiet = TRUE)
  con <- open_result(output)
  on.exit(DBI::dbDisconnect(con))
  root <- DBI::dbGetQuery(con, "SELECT hospital_name, last_updated_on,
    declared_version, license_state, confirm_attestation, attester_name FROM mrf_file")
  expect_equal(root$hospital_name, "Fictional Maplebrook Regional Hospital")
  expect_equal(root$last_updated_on, "2026-11-15")
  expect_equal(root$declared_version, "3.0.0")
  expect_equal(root$license_state, "IL")
  expect_true(root$confirm_attestation)
  expect_equal(root$attester_name, "Taylor Imaginary")
  services <- DBI::dbGetQuery(con, "SELECT file_id, service_id, description
    FROM service ORDER BY service_id")
  expect_equal(services$file_id, rep(1L, 4))
  expect_equal(services$service_id, 1:4)
  expect_equal(services$description[c(1, 3)],
               rep("Brain MRI without contrast", 2))
  codes <- DBI::dbGetQuery(con, "SELECT service_id, code_id, code, code_type
    FROM service_code ORDER BY service_id, code_id")
  expect_equal(codes$service_id, c(1L, 1L, 2L, 2L, 3L, 3L, 4L))
  expect_equal(codes$code_id, c(1L, 2L, 1L, 2L, 1L, 2L, 1L))
  expect_equal(codes$code[c(2, 5)], c("70551", "70551"))
  expect_equal(codes$code_type[c(2, 6)], c("CPT", "LOCAL"))
  charges <- DBI::dbGetQuery(con, "SELECT service_id, charge_id, setting,
    gross_charge, minimum FROM charge ORDER BY service_id, charge_id")
  expect_equal(charges$service_id, c(1L, 1L, 2L, 3L, 4L))
  expect_equal(charges$charge_id, c(1L, 2L, 1L, 1L, 1L))
  expect_equal(as.numeric(charges$gross_charge[[1L]]), 1800)
  expect_true(is.na(charges$gross_charge[[2L]]))
  expect_equal(charges$setting[[2L]], "inpatient")
  expect_true(all(is.na(DBI::dbGetQuery(con,
    "SELECT billing_class FROM charge")$billing_class)))
  payers <- DBI::dbGetQuery(con, "SELECT service_id, charge_id, payer_id,
    standard_charge_dollar, standard_charge_percentage,
    standard_charge_algorithm, allowed_amount_count
    FROM payer_charge ORDER BY service_id, charge_id, payer_id")
  expect_equal(payers$payer_id[c(1, 2, 3, 4)], c(1L, 2L, 1L, 2L))
  expect_equal(sum(!is.na(payers$standard_charge_dollar)), 5)
  expect_equal(sum(!is.na(payers$standard_charge_percentage)), 1)
  expect_equal(sum(!is.na(payers$standard_charge_algorithm)), 1)
  expect_equal(as.numeric(payers$standard_charge_percentage[[3L]]), 70.5)
  expect_equal(payers$allowed_amount_count[c(3, 4)], c("12", "1 through 10"))
  expect_equal(DBI::dbGetQuery(con, "SELECT package_version, schema_version
    FROM database_metadata")$package_version, "0.0.0.9000")
})

test_that("schema has physical types, columns and key constraints", {
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(example_path("basic"), output, quiet = TRUE)
  con <- DBI::dbConnect(duckdb::duckdb(), dbdir = output)
  on.exit(DBI::dbDisconnect(con))
  columns <- DBI::dbGetQuery(con, "DESCRIBE payer_charge")
  expect_setequal(columns$column_name, c(
    "file_id", "service_id", "charge_id", "payer_id", "payer_name",
    "plan_name", "methodology", "standard_charge_dollar",
    "standard_charge_percentage", "standard_charge_algorithm",
    "median_amount", "percentile_10_amount", "percentile_90_amount",
    "allowed_amount_count", "additional_payer_notes"))
  numeric_columns <- list(
    service_drug = "drug_unit",
    charge = c("gross_charge", "discounted_cash", "minimum", "maximum"),
    payer_charge = c("standard_charge_dollar", "standard_charge_percentage",
                     "median_amount", "percentile_10_amount",
                     "percentile_90_amount")
  )
  for (relation in names(numeric_columns)) {
    types <- DBI::dbGetQuery(con, paste("DESCRIBE", relation))
    expect_equal(types$column_type[match(numeric_columns[[relation]],
                                         types$column_name)],
                 rep("DOUBLE", length(numeric_columns[[relation]])))
  }
  expect_equal(columns$column_type[columns$column_name == "file_id"], "INTEGER")
  expect_equal(DBI::dbGetQuery(con, "DESCRIBE source_file")$column_type[[3L]],
               "BIGINT")
  expect_equal(DBI::dbGetQuery(con, "DESCRIBE file_summary")$column_type[[3L]],
               "BIGINT")
  expect_equal(DBI::dbGetQuery(con, "DESCRIBE database_metadata")$column_type[[1L]],
               "TIMESTAMP WITH TIME ZONE")
  expect_error(DBI::dbExecute(con, "INSERT INTO service (file_id, service_id)
    VALUES (1, 1)"), "[Cc]onstraint")
  expect_error(DBI::dbExecute(con, "INSERT INTO service_code
    (file_id, service_id, code_id) VALUES (1, 99, 1)"), "[Cc]onstraint")
})

test_that("recoverable numeric issues retain records and have source paths", {
  source <- tempfile(fileext = ".json")
  content <- readLines(example_path("basic"), warn = FALSE)
  content <- sub('"gross_charge": 82[.]0',
                 '"gross_charge": "N/A"', content)
  content <- sub('"discounted_cash": 58[.]0',
                 '"discounted_cash": "Infinity"', content)
  content <- sub('"gross_charge": 240[.]0',
                 '"gross_charge": 2.4e2', content)
  content <- sub('"standard_charge_dollar": 52[.]0',
                 '"standard_charge_dollar": "52.5"', content)
  content <- sub('"standard_charge_dollar": 142[.]0',
                 '"standard_charge_dollar": "bad-dollar"', content)
  expect_true(any(grepl('"standard_charge_dollar": "bad-dollar"', content)))
  writeLines(content, source)
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(source, output, quiet = TRUE)
  con <- open_result(output)
  on.exit(DBI::dbDisconnect(con))
  expect_equal(DBI::dbGetQuery(con, "SELECT status FROM source_file")$status,
               "success")
  charge <- DBI::dbGetQuery(con, "SELECT service_id, gross_charge,
    discounted_cash, minimum FROM charge ORDER BY service_id")
  expect_equal(charge$service_id, 1:2)
  expect_true(is.na(charge$gross_charge[[1L]]))
  expect_true(is.na(charge$discounted_cash[[1L]]))
  expect_equal(charge$minimum[[1L]], 52)
  expect_equal(charge$gross_charge[[2L]], 240)
  payer <- DBI::dbGetQuery(con, "SELECT payer_name,
    standard_charge_dollar FROM payer_charge ORDER BY service_id")
  expect_equal(payer$payer_name[[1L]], "Fictional Cedar Health")
  expect_equal(payer$standard_charge_dollar[[1L]], 52.5)
  expect_true(is.na(payer$standard_charge_dollar[[2L]]))
  findings <- DBI::dbGetQuery(con, "SELECT diagnostic_id, source_path, message
    FROM diagnostic ORDER BY diagnostic_id")
  expect_equal(findings$diagnostic_id, 1:4)
  expect_setequal(na.omit(findings$source_path), c(
    "standard_charge_information[1].standard_charges[1].gross_charge",
    "standard_charge_information[1].standard_charges[1].discounted_cash",
    paste0("standard_charge_information[2].standard_charges[1].",
           "payers_information[1].standard_charge_dollar")))
  expect_true(all(grepl("stored as NULL", findings$message[1:3], fixed = TRUE)))
  expect_true(is.na(findings$source_path[[4L]]))
  expect_equal(DBI::dbGetQuery(con, "SELECT row_count FROM file_summary
    WHERE relation_name = 'charge'")$row_count, 2)
  expect_equal(DBI::dbGetQuery(con, "SELECT row_count FROM file_summary
    WHERE relation_name = 'payer_charge'")$row_count, 2)
})

test_that("genuine processing failures leave no apparently successful rows", {
  for (path in c(test_path("fixtures", "malformed-json.json"),
                 test_path("fixtures", "unsupported-declared-version.json"))) {
    output <- tempfile(fileext = ".duckdb")
    expect_error(mrf_parse(path, output, quiet = TRUE), "database retained")
    con <- open_result(output)
    expect_equal(DBI::dbGetQuery(con, "SELECT status FROM source_file")$status,
                 "failed")
    expect_equal(DBI::dbGetQuery(con, "SELECT count(*) AS n FROM service")$n, 0)
    expect_equal(DBI::dbGetQuery(con, "SELECT count(*) AS n FROM mrf_file")$n, 0)
    expect_equal(DBI::dbGetQuery(con, "SELECT count(*) AS n FROM file_summary")$n, 0)
    expect_match(DBI::dbGetQuery(con, "SELECT message FROM diagnostic")$message,
                 "Core extraction failed")
    DBI::dbDisconnect(con)
  }
})

test_that("existing output is protected and feedback can be suppressed", {
  output <- tempfile(fileext = ".duckdb")
  writeLines("keep", output)
  expect_error(mrf_parse(example_path("basic"), output, quiet = TRUE),
               "already exists")
  expect_equal(readLines(output), "keep")
  unlink(output)
  expect_silent(mrf_parse(example_path("basic"), output, quiet = TRUE))
  output2 <- tempfile(fileext = ".duckdb")
  expect_message(mrf_parse(example_path("basic"), output2),
                 "Extracting")
})

test_that("a completed database reopens without the source file", {
  source <- tempfile(fileext = ".json")
  file.copy(example_path("basic"), source)
  output <- tempfile(fileext = ".duckdb")
  result <- mrf_parse(source, output, quiet = TRUE)
  expect_identical(result, normalizePath(output))
  unlink(source)
  con <- open_result(output)
  on.exit(DBI::dbDisconnect(con))
  expect_equal(DBI::dbGetQuery(con, "SELECT hospital_name FROM mrf_file")$hospital_name,
               "Fictional Willowmere Community Hospital")
})
