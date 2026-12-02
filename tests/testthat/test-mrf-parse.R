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
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  expected <- list(basic = c(1L, 2L, 2L, 2L, 2L),
                   detailed = c(1L, 4L, 7L, 5L, 7L))
  context_expected <- list(basic = c(1L, 1L, 0L),
                           detailed = c(2L, 2L, 1L))
  remaining_expected <- list(basic = c(0L, 0L, 0L, 0L),
                             detailed = c(1L, 1L, 1L, 2L))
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
    expect_equal(unname(counts[c("file_location", "file_npi", "service_drug")]),
                 as.numeric(context_expected[[name]]))
    expect_equal(unname(counts[c("contract_provision", "charge_modifier",
                                 "modifier", "modifier_payer")]),
                 as.numeric(remaining_expected[[name]]))
    summary <- DBI::dbGetQuery(con, "SELECT relation_name, row_count FROM file_summary")
    expect_setequal(summary$relation_name, source_relations)
    expect_equal(setNames(as.numeric(summary$row_count), summary$relation_name)[source_relations],
                 counts[source_relations])
    expect_equal(DBI::dbGetQuery(con, "SELECT file_id, status, file_name FROM source_file")$file_id, 1)
    expect_equal(DBI::dbGetQuery(con, "SELECT status FROM source_file")$status, "success")
    expect_equal(DBI::dbGetQuery(con, "SELECT count(*) AS n FROM database_metadata")$n, 1)
    findings <- DBI::dbGetQuery(con, "SELECT source_path, message FROM diagnostic")
    expect_equal(nrow(findings), 0L)
    expect_match(DBI::dbGetQuery(con, "SELECT sha256 FROM source_file")$sha256,
                 "^[0-9a-f]{64}$")
    DBI::dbDisconnect(con)
  }
})

test_that("locations, NPIs, and drug object preserve their source positions", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(example_path("detailed"), output, quiet = TRUE)
  con <- open_result(output)
  on.exit(DBI::dbDisconnect(con))
  locations <- DBI::dbGetQuery(con, "SELECT file_id, location_id,
    location_name, hospital_address FROM file_location ORDER BY location_id")
  expect_equal(locations$file_id, c(1L, 1L))
  expect_equal(locations$location_id, 1:2)
  expect_equal(locations$location_name,
               c("Maplebrook North Campus", "Maplebrook East Campus"))
  expect_equal(locations$hospital_address,
               c("202 Invented Avenue, Sampletown, IL 60000",
                 "404 Story Lane, Sampletown, IL 60000"))
  npis <- DBI::dbGetQuery(con, "SELECT file_id, npi_id, type_2_npi
    FROM file_npi ORDER BY npi_id")
  expect_equal(npis$file_id, c(1L, 1L))
  expect_equal(npis$npi_id, 1:2)
  expect_equal(npis$type_2_npi, c("1999999984", "1999999976"))
  drug <- DBI::dbGetQuery(con, "SELECT file_id, service_id, drug_unit, drug_type
    FROM service_drug")
  expect_equal(drug$file_id, 1L)
  expect_equal(drug$service_id, 2L)
  expect_equal(drug$drug_unit, 1)
  expect_equal(drug$drug_type, "UN")
})

test_that("unequal location arrays keep the unmatched position", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  path <- test_path("fixtures", "unequal-location-addresses.json")
  info <- mrf_inspect(path)
  expect_equal(info$location_name_count, 2L)
  expect_equal(info$hospital_address_count, 1L)
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(path, output, quiet = TRUE)
  con <- open_result(output)
  on.exit(DBI::dbDisconnect(con))
  locations <- DBI::dbGetQuery(con, "SELECT location_id, location_name,
    hospital_address FROM file_location ORDER BY location_id")
  expect_equal(locations$location_id, 1:2)
  expect_equal(locations$location_name, c("Fixture Campus", "Fixture Annex"))
  expect_equal(locations$hospital_address[[1L]],
               "1 Test Street, Exampleville, IL 60000")
  expect_true(is.na(locations$hospital_address[[2L]]))
  expect_equal(DBI::dbGetQuery(con, "SELECT row_count FROM file_summary
    WHERE relation_name = 'file_location'")$row_count, 2)
  findings <- DBI::dbGetQuery(con, "SELECT diagnostic_id, source_path, message
    FROM diagnostic ORDER BY diagnostic_id")
  expect_equal(findings$diagnostic_id, 1L)
  expect_true(all(is.na(findings$source_path)))
  expect_match(findings$message[[1L]], "unmatched positions")
})

test_that("an extra address also survives positional pairing", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  content <- readLines(example_path("basic"), warn = FALSE)
  content <- sub('"101 Imaginary Way, Exampleville, IL 60000"',
                 paste0('"101 Imaginary Way, Exampleville, IL 60000", ',
                        '"202 Example Road, Exampleville, IL 60000"'), content)
  source <- tempfile(fileext = ".json")
  writeLines(content, source)
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(source, output, quiet = TRUE)
  con <- open_result(output)
  on.exit(DBI::dbDisconnect(con))
  locations <- DBI::dbGetQuery(con, "SELECT location_id, location_name,
    hospital_address FROM file_location ORDER BY location_id")
  expect_equal(locations$location_id, 1:2)
  expect_true(is.na(locations$location_name[[2L]]))
  expect_equal(locations$hospital_address[[2L]],
               "202 Example Road, Exampleville, IL 60000")
  expect_equal(DBI::dbGetQuery(con, "SELECT status FROM source_file")$status,
               "success")
})

test_that("repeated NPI values remain separate occurrences", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  content <- readLines(example_path("detailed"), warn = FALSE)
  content <- sub('"1999999976"', '"1999999984"', content)
  source <- tempfile(fileext = ".json")
  writeLines(content, source)
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(source, output, quiet = TRUE)
  con <- open_result(output)
  on.exit(DBI::dbDisconnect(con))
  npis <- DBI::dbGetQuery(con, "SELECT npi_id, type_2_npi
    FROM file_npi ORDER BY npi_id")
  expect_equal(npis$npi_id, 1:2)
  expect_equal(npis$type_2_npi, rep("1999999984", 2))
})

test_that("drug conversion findings coexist with charge and payer findings", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  content <- readLines(example_path("detailed"), warn = FALSE)
  content <- sub('"unit": 1,', '"unit": "bad-unit",', content)
  content <- sub('"gross_charge": 1800[.]0',
                 '"gross_charge": "bad-price"', content)
  content <- sub('"standard_charge_dollar": 900[.]0',
                 '"standard_charge_dollar": "bad-payer-price"', content)
  source <- tempfile(fileext = ".json")
  writeLines(content, source)
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(source, output, quiet = TRUE)
  con <- open_result(output)
  on.exit(DBI::dbDisconnect(con))
  expect_equal(DBI::dbGetQuery(con, "SELECT status FROM source_file")$status,
               "success")
  drug <- DBI::dbGetQuery(con, "SELECT service_id, drug_unit, drug_type
    FROM service_drug")
  expect_equal(drug$service_id, 2L)
  expect_true(is.na(drug$drug_unit))
  expect_equal(drug$drug_type, "UN")
  expect_true(is.na(DBI::dbGetQuery(con, "SELECT gross_charge FROM charge
    WHERE service_id = 1 AND charge_id = 1")$gross_charge))
  expect_true(is.na(DBI::dbGetQuery(con, "SELECT standard_charge_dollar
    FROM payer_charge WHERE service_id = 1 AND charge_id = 1 AND payer_id = 1"
    )$standard_charge_dollar))
  findings <- DBI::dbGetQuery(con, "SELECT diagnostic_id, source_path
    FROM diagnostic ORDER BY diagnostic_id")
  expect_equal(findings$diagnostic_id, 1:3)
  expect_setequal(na.omit(findings$source_path), c(
    "standard_charge_information[2].drug_information.unit",
    "standard_charge_information[1].standard_charges[1].gross_charge",
    paste0("standard_charge_information[1].standard_charges[1].",
           "payers_information[1].standard_charge_dollar")))
  summaries <- DBI::dbGetQuery(con, "SELECT relation_name, row_count
    FROM file_summary WHERE relation_name IN ('service_drug', 'charge', 'payer_charge')")
  expect_equal(unname(setNames(summaries$row_count, summaries$relation_name)[
    c("service_drug", "charge", "payer_charge")]), c(1, 5, 7))
})

test_that("a present drug object with missing unit remains a row", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  content <- readLines(example_path("detailed"), warn = FALSE)
  content <- content[!grepl('"unit": 1,', content)]
  source <- tempfile(fileext = ".json")
  writeLines(content, source)
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(source, output, quiet = TRUE)
  con <- open_result(output)
  on.exit(DBI::dbDisconnect(con))
  drug <- DBI::dbGetQuery(con, "SELECT service_id, drug_unit, drug_type
    FROM service_drug")
  expect_equal(drug$service_id, 2L)
  expect_true(is.na(drug$drug_unit))
  expect_equal(drug$drug_type, "UN")
  expect_equal(DBI::dbGetQuery(con, "SELECT count(*) AS n FROM diagnostic")$n,
               0)
})

test_that("detailed source positions, sibling arrays, and price forms survive", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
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
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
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
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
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
  expect_equal(findings$diagnostic_id, 1:3)
  expect_setequal(na.omit(findings$source_path), c(
    "standard_charge_information[1].standard_charges[1].gross_charge",
    "standard_charge_information[1].standard_charges[1].discounted_cash",
    paste0("standard_charge_information[2].standard_charges[1].",
           "payers_information[1].standard_charge_dollar")))
  expect_true(all(grepl("stored as NULL", findings$message[1:3], fixed = TRUE)))
  expect_equal(DBI::dbGetQuery(con, "SELECT row_count FROM file_summary
    WHERE relation_name = 'charge'")$row_count, 2)
  expect_equal(DBI::dbGetQuery(con, "SELECT row_count FROM file_summary
    WHERE relation_name = 'payer_charge'")$row_count, 2)
})

test_that("genuine processing failures leave no apparently successful rows", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  for (path in c(test_path("fixtures", "malformed-json.json"),
                 test_path("fixtures", "unsupported-declared-version.json"))) {
    output <- tempfile(fileext = ".duckdb")
    expect_identical(mrf_parse(path, output, quiet = TRUE),
                     normalizePath(output))
    con <- open_result(output)
    expect_equal(DBI::dbGetQuery(con, "SELECT status FROM source_file")$status,
                 "failed")
    expect_equal(DBI::dbGetQuery(con, "SELECT count(*) AS n FROM service")$n, 0)
    expect_equal(DBI::dbGetQuery(con, "SELECT count(*) AS n FROM mrf_file")$n, 0)
    expect_equal(DBI::dbGetQuery(con, "SELECT count(*) AS n FROM file_summary")$n, 0)
    expect_match(DBI::dbGetQuery(con, "SELECT message FROM diagnostic")$message,
                 "Extraction failed")
    DBI::dbDisconnect(con)
  }
})

test_that("an existing output is protected before reading JSON", {
  output <- tempfile(fileext = ".duckdb")
  writeLines("keep", output)
  expect_error(mrf_parse(example_path("basic"), output, quiet = TRUE),
               "already exists")
  expect_equal(readLines(output), "keep")
})

test_that("feedback can be suppressed", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  output <- tempfile(fileext = ".duckdb")
  expect_silent(mrf_parse(example_path("basic"), output, quiet = TRUE))
  output2 <- tempfile(fileext = ".duckdb")
  expect_message(mrf_parse(example_path("basic"), output2),
                 "Extracting")
})

test_that("a completed database reopens without the source file", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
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
