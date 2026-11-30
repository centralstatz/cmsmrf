test_that("the static reference matches the approved CMS HPT JSON snapshot", {
  reference <- mrf_specification()

  expect_type(reference, "list")
  expect_setequal(
    names(reference),
    c(
      "family", "format", "schema_version", "dictionary_version",
      "reference_date", "source_organization", "repository_url",
      "repository_commit", "schema_url", "dictionary_url"
    )
  )
  expect_true(all(vapply(reference, function(value) {
    is.character(value) && length(value) == 1L && !is.na(value)
  }, logical(1))))

  expect_identical(reference$family, "CMS Hospital Price Transparency (HPT)")
  expect_identical(reference$format, "JSON")
  expect_identical(reference$schema_version, "3.0.0")
  expect_identical(reference$dictionary_version, "3.0")
  expect_identical(reference$reference_date, "2026-11-27")
  expect_identical(
    reference$source_organization,
    "Centers for Medicare & Medicaid Services (CMS)"
  )
  expect_identical(
    reference$repository_url,
    "https://github.com/CMSgov/hospital-price-transparency"
  )
  expect_identical(
    reference$repository_commit,
    "6855f04377ec6e87f88798cd618a27a826eebd2a"
  )
  expect_identical(
    reference$schema_url,
    paste0(
      "https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/",
      "6855f04377ec6e87f88798cd618a27a826eebd2a/",
      "Machine-readable%20file/documentation/JSON/schemas/",
      "V3.0.0_Hospital_price_transparency_schema.json"
    )
  )
  expect_identical(
    reference$dictionary_url,
    paste0(
      "https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/",
      "6855f04377ec6e87f88798cd618a27a826eebd2a/",
      "Machine-readable%20file/documentation/JSON/README.md"
    )
  )
  expect_identical(mrf_specification(), reference)
})
