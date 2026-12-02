#' Inspect one HPT JSON source
#'
#' Read a small overview of one local Hospital Price Transparency JSON file
#' without creating a database or extracting relational records. Inspection
#' describes the source; it is not a CMS compliance assessment or a dry run of
#' [mrf_parse()].
#'
#' @param path Path to one local JSON file.
#'
#' @details
#' The result reports file identity and bytes, hospital name, declared version,
#' update date, counts of root location names, addresses, NPIs, and service
#' occurrences, and whether selected optional root fields are present. Counts
#' describe source arrays, not materialized database rows. Availability flags
#' indicate field presence after projection, not successful extraction or
#' validation. `supported_version` compares the declared version with the
#' package's current HPT JSON schema version from [mrf_specification()]. An
#' unsupported version can be inspected, but [mrf_parse()] will not treat it
#' as supported v3 data. Unreadable JSON produces an error.
#'
#' @return A named list of small source facts. `file_size_bytes` and count
#'   values are numeric; availability and support flags are logical. No custom
#'   class or persistent database is created.
#' @seealso [mrf_example()] for a bundled source to inspect, and [mrf_parse()]
#'   for extraction into a database.
#' @examplesIf cmsmrf:::mrf_json_available()
#' mrf_inspect(mrf_example("basic"))
#' @export
mrf_inspect <- function(path) {
  source_path <- mrf_source_path(path)
  file_size <- file.info(source_path)$size
  con <- suppressMessages(DBI::dbConnect(duckdb::duckdb(), dbdir = ":memory:"))
  on.exit(DBI::dbDisconnect(con), add = TRUE)
  reader <- mrf_json_reader(con, source_path, file_size)
  root <- mrf_root_context(con, reader, inspection = TRUE)
  if (nrow(root) != 1L) {
    stop("The source must contain one JSON root.", call. = FALSE)
  }
  supported <- mrf_specification()$schema_version
  list(
    file_path = source_path,
    file_name = basename(source_path),
    file_size_bytes = file_size,
    hospital_name = root$hospital_name[[1L]],
    declared_version = root$version[[1L]],
    supported_schema_version = supported,
    supported_version = !is.na(root$version[[1L]]) &&
      root$version[[1L]] == supported,
    last_updated_on = root$last_updated_on[[1L]],
    location_name_count = root$location_name_count[[1L]],
    hospital_address_count = root$hospital_address_count[[1L]],
    type_2_npi_count = root$type_2_npi_count[[1L]],
    service_count = root$service_count[[1L]],
    has_financial_aid_policy = root$has_financial_aid_policy[[1L]],
    has_contract_provisions = root$has_contract_provisions[[1L]],
    has_modifiers = root$has_modifiers[[1L]]
  )
}
