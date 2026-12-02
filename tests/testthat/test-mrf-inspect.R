test_that("inspection returns small source facts for both examples", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  expected <- list(
    basic = list(
      hospital = "Fictional Willowmere Community Hospital",
      counts = c(1L, 1L, 1L, 2L),
      optional = c(FALSE, FALSE, FALSE)
    ),
    detailed = list(
      hospital = "Fictional Maplebrook Regional Hospital",
      counts = c(2L, 2L, 2L, 4L),
      optional = c(TRUE, TRUE, TRUE)
    )
  )
  for (name in names(expected)) {
    path <- system.file("examples", paste0("hospital-", name, ".json"),
                        package = "cmsmrf", mustWork = TRUE)
    before <- list.files(tempdir(), pattern = "[.]duckdb$", full.names = TRUE)
    info <- mrf_inspect(path)
    after <- list.files(tempdir(), pattern = "[.]duckdb$", full.names = TRUE)
    expect_identical(before, after)
    expect_type(info, "list")
    expect_identical(info$file_path, normalizePath(path))
    expect_identical(info$file_name, basename(path))
    expect_equal(info$file_size_bytes, file.info(path)$size)
    expect_identical(info$hospital_name, expected[[name]]$hospital)
    expect_identical(info$declared_version, "3.0.0")
    expect_identical(info$supported_schema_version, "3.0.0")
    expect_true(info$supported_version)
    expect_identical(info$last_updated_on, "2026-11-15")
    expect_equal(unname(unlist(info[c("location_name_count", "hospital_address_count",
                                      "type_2_npi_count", "service_count")])),
                 expected[[name]]$counts)
    expect_identical(unname(unlist(info[c("has_financial_aid_policy",
                                          "has_contract_provisions", "has_modifiers")])),
                     expected[[name]]$optional)
  }
})

test_that("inspection reports unsupported versions and unreadable input honestly", {
  skip_if_not(mrf_json_available(), "DuckDB JSON extension unavailable")
  unsupported <- test_path("fixtures", "unsupported-declared-version.json")
  info <- mrf_inspect(unsupported)
  expect_identical(info$declared_version, "2.0.0")
  expect_identical(info$supported_schema_version, "3.0.0")
  expect_false(info$supported_version)
  expect_error(mrf_inspect(test_path("fixtures", "malformed-json.json")))
})

test_that("inspection rejects an absent input before reading JSON", {
  expect_error(mrf_inspect(tempfile(fileext = ".json")), "existing local JSON")
})
