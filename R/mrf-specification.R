#' CMS Hospital Price Transparency JSON specification reference
#'
#' Return the static CMS Hospital Price Transparency (HPT) JSON reference used
#' to develop `cmsmrf`. This function works locally and does not retrieve the
#' latest CMS specification or assess whether an individual MRF conforms to it.
#'
#' @details
#' The current reference is JSON schema V3.0.0 and data dictionary v3.0 at
#' CMS repository commit `6855f04377ec6e87f88798cd618a27a826eebd2a`.
#' The schema and dictionary have distinct version labels. `reference_date`
#' records when this package's development reference was established; it is
#' neither a CMS publication date nor a regulatory applicability date.
#' `repository_commit` identifies the examined CMS repository snapshot. The
#' schema and dictionary URLs point to artifacts at that commit.
#'
#' @return A named list of character values:
#' * `family`: CMS specification family.
#' * `format`: physical input format targeted by this reference.
#' * `schema_version` and `dictionary_version`: CMS artifact labels.
#' * `reference_date`: package development reference date (`YYYY-MM-DD`).
#' * `source_organization`: organization publishing the artifacts.
#' * `repository_url` and `repository_commit`: source repository and snapshot.
#' * `schema_url` and `dictionary_url`: commit-pinned artifact links.
#' @seealso [mrf_example()] for fictional sources that use the supported format.
#'
#' @examples
#' reference <- mrf_specification()
#' reference$schema_version
#' reference$schema_url
#'
#' @export
mrf_specification <- function() {
  commit <- "6855f04377ec6e87f88798cd618a27a826eebd2a"
  json_base <- paste0(
    "https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/",
    commit,
    "/Machine-readable%20file/documentation/JSON/"
  )

  list(
    family = "CMS Hospital Price Transparency (HPT)",
    format = "JSON",
    schema_version = "3.0.0",
    dictionary_version = "3.0",
    reference_date = "2026-11-27",
    source_organization = "Centers for Medicare & Medicaid Services (CMS)",
    repository_url = "https://github.com/CMSgov/hospital-price-transparency",
    repository_commit = commit,
    schema_url = paste0(
      json_base,
      "schemas/V3.0.0_Hospital_price_transparency_schema.json"
    ),
    dictionary_url = paste0(json_base, "README.md")
  )
}
