coverage_example <- function(name) {
  system.file("examples", paste0("hospital-", name, ".json"),
              package = "cmsmrf", mustWork = TRUE)
}

coverage_open <- function(path) {
  suppressMessages(DBI::dbConnect(duckdb::duckdb(), dbdir = path,
                                  read_only = TRUE))
}

test_that("the detailed source materializes remaining fields and relations", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(c(coverage_example("basic"), coverage_example("detailed")),
            output, quiet = TRUE)
  con <- coverage_open(output)
  on.exit(DBI::dbDisconnect(con))
  roots <- DBI::dbGetQuery(con, "
    SELECT file_id, financial_aid_policy FROM mrf_file ORDER BY file_id")
  expect_equal(roots$file_id, 1:2)
  expect_true(is.na(roots$financial_aid_policy[[1L]]))
  expect_equal(roots$financial_aid_policy[[2L]],
    "Fictional demonstration policy: reduced charges may be available to qualifying patients.")

  charges <- DBI::dbGetQuery(con, "
    SELECT service_id, charge_id, billing_class, additional_generic_notes
    FROM charge WHERE file_id = 2 ORDER BY service_id, charge_id")
  expect_equal(charges$billing_class,
               c("facility", "facility", "facility", "professional", "facility"))
  expect_match(charges$additional_generic_notes[[1L]], "technical component")
  expect_match(charges$additional_generic_notes[[2L]], "patient acuity")
  expect_true(all(is.na(charges$additional_generic_notes[3:5])))

  payer <- DBI::dbGetQuery(con, "
    SELECT payer_id, standard_charge_percentage, standard_charge_algorithm,
           median_amount, percentile_10_amount, percentile_90_amount,
           allowed_amount_count, additional_payer_notes
    FROM payer_charge
    WHERE file_id = 2 AND service_id = 1 AND charge_id = 2
    ORDER BY payer_id")
  expect_equal(payer$median_amount, c(1350, 980))
  expect_equal(payer$percentile_10_amount, c(1050, 850))
  expect_equal(payer$percentile_90_amount, c(1650, 1200))
  expect_equal(payer$allowed_amount_count, c("12", "1 through 10"))
  expect_equal(payer$standard_charge_percentage[[1L]], 70.5)
  expect_match(payer$standard_charge_algorithm[[2L]], "acuity tier")
  expect_match(payer$additional_payer_notes[[1L]], "final inpatient claim")
  expect_match(payer$additional_payer_notes[[2L]], "acuity-tier arrangement")

  provision <- DBI::dbGetQuery(con, "
    SELECT file_id, provision_id, payer_name, plan_name, provisions
    FROM contract_provision")
  expect_equal(provision$file_id, 2L)
  expect_equal(provision$provision_id, 1L)
  expect_equal(provision$payer_name, "Fictional Cedar Health")
  expect_equal(provision$plan_name, "Cedar Select")
  expect_match(provision$provisions, "claim-level outlier")
  modifier <- DBI::dbGetQuery(con, "
    SELECT file_id, modifier_id, modifier_code, description, setting
    FROM modifier")
  expect_equal(modifier$file_id, 2L)
  expect_equal(modifier$modifier_id, 1L)
  expect_equal(modifier$modifier_code, "TC")
  expect_equal(modifier$description, "Technical component only")
  expect_equal(modifier$setting, "outpatient")
  modifier_payers <- DBI::dbGetQuery(con, "
    SELECT file_id, modifier_id, modifier_payer_id, payer_name, plan_name
    FROM modifier_payer ORDER BY modifier_payer_id")
  expect_equal(modifier_payers$file_id, c(2L, 2L))
  expect_equal(modifier_payers$modifier_id, c(1L, 1L))
  expect_equal(modifier_payers$modifier_payer_id, 1:2)
  expect_equal(modifier_payers$payer_name,
               c("Fictional Cedar Health", "Fictional Harbor Plan"))
  expect_equal(modifier_payers$plan_name,
               c("Cedar Select", "Harbor Choice"))
  expect_equal(DBI::dbGetQuery(con, "
    SELECT description FROM modifier_payer ORDER BY modifier_payer_id")$description,
    c("Fictional technical-component terms are described at contract level; no adjustment is calculated here.",
      "Fictional technical-component terms may affect the final claim; this description supplies context only."))
  ref <- DBI::dbGetQuery(con, "SELECT * FROM charge_modifier")
  expect_equal(unname(unlist(ref[1L, ])),
               c(2, 1, 1, 1, "TC", 1))

  counts <- DBI::dbGetQuery(con, "
    SELECT file_id, relation_name, row_count FROM file_summary
    WHERE relation_name IN ('contract_provision', 'modifier',
                            'modifier_payer', 'charge_modifier')
    ORDER BY file_id, relation_name")
  expect_equal(counts$row_count, c(0, 0, 0, 0, 1, 1, 1, 2))
  expect_equal(DBI::dbGetQuery(con, "
    SELECT file_id, count(*) AS n FROM file_summary GROUP BY file_id
    ORDER BY file_id")$n, c(12, 12))
  expect_equal(DBI::dbGetQuery(con, "
    SELECT status FROM source_file ORDER BY file_id")$status,
    c("success", "success"))
})

test_that("historical amounts use ordinary conversion with field paths", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  content <- readLines(coverage_example("detailed"), warn = FALSE)
  content <- sub('"10th_percentile": 1050[.]0',
                 '"10th_percentile": "1050.5"', content)
  content <- sub('"median_amount": 1350[.]0',
                 '"median_amount": "not-a-number"', content)
  content <- sub('"90th_percentile": 1650[.]0',
                 '"90th_percentile": "Infinity"', content)
  content <- content[!grepl('"10th_percentile": 850[.]0,', content)]
  content <- sub('"median_amount": 980[.]0',
                 '"median_amount": -980.0', content)
  content <- sub('"billing_class": "facility"',
                 '"billing_class": "unexpected but readable"', content)
  source <- tempfile(fileext = ".json")
  writeLines(content, source)
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(source, output, quiet = TRUE)
  con <- coverage_open(output)
  on.exit(DBI::dbDisconnect(con))
  expect_equal(DBI::dbGetQuery(con, "SELECT status FROM source_file")$status,
               "success")
  payer <- DBI::dbGetQuery(con, "
    SELECT payer_id, median_amount, percentile_10_amount,
           percentile_90_amount, allowed_amount_count
    FROM payer_charge WHERE service_id = 1 AND charge_id = 2
    ORDER BY payer_id")
  expect_true(is.na(payer$median_amount[[1L]]))
  expect_equal(payer$percentile_10_amount[[1L]], 1050.5)
  expect_true(is.na(payer$percentile_90_amount[[1L]]))
  expect_equal(payer$median_amount[[2L]], -980)
  expect_true(is.na(payer$percentile_10_amount[[2L]]))
  expect_equal(payer$allowed_amount_count, c("12", "1 through 10"))
  expect_equal(DBI::dbGetQuery(con, "
    SELECT billing_class FROM charge WHERE service_id = 1 AND charge_id = 1")$billing_class,
    "unexpected but readable")
  paths <- DBI::dbGetQuery(con, "
    SELECT source_path FROM diagnostic WHERE source_path IS NOT NULL")$source_path
  expect_setequal(paths, c(
    "standard_charge_information[1].standard_charges[2].payers_information[1].median_amount",
    "standard_charge_information[1].standard_charges[2].payers_information[1].90th_percentile"))
})

test_that("modifier references resolve only to a unique definition in the same file", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  ambiguous <- readLines(test_path("fixtures", "ambiguous-modifier-code.json"),
                         warn = FALSE)
  ambiguous <- sub('            "TC"$',
                   '            "TC", "TC", "NO", "tc"', ambiguous)
  first <- tempfile(fileext = ".json")
  writeLines(ambiguous, first)
  unique <- readLines(coverage_example("detailed"), warn = FALSE)
  unique <- sub('            "TC"$', '            "NO"', unique)
  unique <- sub('"code": "TC"', '"code": "NO"', unique)
  second <- tempfile(fileext = ".json")
  writeLines(unique, second)

  output <- tempfile(fileext = ".duckdb")
  mrf_parse(c(first, second), output, quiet = TRUE)
  con <- coverage_open(output)
  on.exit(DBI::dbDisconnect(con))
  expect_equal(DBI::dbGetQuery(con, "
    SELECT status FROM source_file ORDER BY file_id")$status,
    c("success", "success"))
  refs <- DBI::dbGetQuery(con, "
    SELECT file_id, service_id, charge_id, modifier_ref_id,
           modifier_code, modifier_id
    FROM charge_modifier ORDER BY file_id, modifier_ref_id")
  expect_equal(refs$file_id, c(1L, 1L, 1L, 1L, 2L))
  expect_equal(refs$modifier_ref_id, c(1L, 2L, 3L, 4L, 1L))
  expect_equal(refs$modifier_code, c("TC", "TC", "NO", "tc", "NO"))
  expect_true(all(is.na(refs$modifier_id[1:4])))
  expect_equal(refs$modifier_id[[5L]], 1L)
  expect_equal(DBI::dbGetQuery(con, "
    SELECT count(*) AS n FROM modifier WHERE file_id = 1")$n, 2)
  findings <- DBI::dbGetQuery(con, "
    SELECT file_id, source_path, message FROM diagnostic
    WHERE source_path IS NOT NULL ORDER BY file_id, source_path")
  expect_equal(findings$file_id, c(1L, 1L, 1L))
  expect_true(all(grepl("modifier_code", findings$source_path, fixed = TRUE)))
  expect_true(any(grepl("No root modifier definition", findings$message,
                        fixed = TRUE)))
  expect_true(any(grepl("2 root modifier definitions", findings$message,
                        fixed = TRUE)))
  expect_true(any(grepl("2 charge reference(s)", findings$message,
                        fixed = TRUE)))
  summary <- DBI::dbGetQuery(con, "
    SELECT file_id, row_count FROM file_summary
    WHERE relation_name = 'charge_modifier' ORDER BY file_id")
  expect_equal(summary$row_count, c(4, 1))
})

test_that("a modifier extraction error rolls back that file before continuation", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  content <- readLines(coverage_example("basic"), warn = FALSE)
  version_line <- which(grepl('"version": "3.0.0"', content, fixed = TRUE))
  content <- append(content, '  "modifier_information": "not-an-array",',
                    after = version_line)
  bad <- tempfile(fileext = ".json")
  writeLines(content, bad)
  output <- tempfile(fileext = ".duckdb")
  mrf_parse(c(bad, coverage_example("detailed")), output, quiet = TRUE)
  con <- coverage_open(output)
  on.exit(DBI::dbDisconnect(con))
  expect_equal(DBI::dbGetQuery(con, "
    SELECT status FROM source_file ORDER BY file_id")$status,
    c("failed", "success"))
  expect_equal(DBI::dbGetQuery(con, "
    SELECT count(*) AS n FROM mrf_file WHERE file_id = 1")$n, 0)
  expect_equal(DBI::dbGetQuery(con, "
    SELECT count(*) AS n FROM contract_provision WHERE file_id = 1")$n, 0)
  expect_equal(DBI::dbGetQuery(con, "
    SELECT count(*) AS n FROM file_summary WHERE file_id = 1")$n, 0)
  expect_equal(DBI::dbGetQuery(con, "
    SELECT count(*) AS n FROM file_summary WHERE file_id = 2")$n, 12)
  expect_equal(DBI::dbGetQuery(con, "
    SELECT count(*) AS n FROM charge_modifier WHERE file_id = 2")$n, 1)
  expect_match(DBI::dbGetQuery(con, "
    SELECT message FROM diagnostic WHERE file_id = 1")$message,
    "Extraction failed")
})
