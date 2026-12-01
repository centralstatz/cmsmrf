mrf_source_path <- function(path) {
  if (!is.character(path) || length(path) != 1L || is.na(path) ||
      !nzchar(path) || !file.exists(path) || dir.exists(path)) {
    stop("`path` must name one existing local JSON file.", call. = FALSE)
  }
  normalizePath(path, mustWork = TRUE)
}

#' Extract one HPT JSON source into a DuckDB database
#'
#' Create the documented 16-table database and populate the current Stage 3
#' source subset from one local Hospital Price Transparency JSON v3 file.
#' This is a working development-stage extraction path, not the complete
#' v0.0.1 extraction scope or a CMS compliance assessment.
#'
#' @param path Path to one local JSON file declaring version `3.0.0`.
#' @param output Path for a new, persistent DuckDB database. An existing file
#'   is never overwritten; its parent directory must exist.
#' @param quiet Set to `TRUE` to suppress start and outcome messages.
#'
#' @details
#' The database has all 16 relations and columns in the
#' [data model][cmsmrf-model]. Extraction currently populates core file,
#' location, NPI, service, optional drug, service-code, charge, and payer-charge
#' fields. Other model fields and four source relations remain unimplemented.
#' A file-wide diagnostic explains this limit; empty tables and `NULL` columns
#' do not establish that the source omitted unimplemented information.
#' The `source_file` row records the attempted filename, byte size, and
#' terminal status; SHA-256 collection is not yet implemented. Successful
#' files have 12 `file_summary` rows containing actual materialized counts.
#'
#' Numeric fields use ordinary `DOUBLE` conversion. A present value that
#' cannot be converted to a finite number is stored as `NULL`, with a
#' source-positioned diagnostic; other usable information is retained.
#' Missing optional values do not generate conversion diagnostics. Unequal
#' location-name and address arrays are paired through the longer array, with
#' a `NULL` counterpart and a file-wide observation. On a
#' genuine processing failure after database creation,
#' the database is retained with a `failed` source row and diagnostic, but no
#' apparently complete source rows or successful-file summaries. The function
#' signals an error containing the output path.
#'
#' Reopen a completed result with `DBI::dbConnect(duckdb::duckdb(),
#' dbdir = output, read_only = TRUE)` and disconnect it with
#' `DBI::dbDisconnect()`. The database does not depend on the original R
#' return value or source file after extraction.
#'
#' @return Invisibly, the normalized output database path on success.
#' @export
mrf_parse <- function(path, output, quiet = FALSE) {
  source_path <- mrf_source_path(path)
  if (!is.character(output) || length(output) != 1L || is.na(output) ||
      !nzchar(output)) {
    stop("`output` must be one new database file path.", call. = FALSE)
  }
  if (!is.logical(quiet) || length(quiet) != 1L || is.na(quiet)) {
    stop("`quiet` must be TRUE or FALSE.", call. = FALSE)
  }
  output_dir <- dirname(output)
  if (!dir.exists(output_dir)) {
    stop("The output parent directory does not exist.", call. = FALSE)
  }
  output_path <- file.path(
    normalizePath(output_dir, mustWork = TRUE), basename(output)
  )
  if (file.exists(output_path) || dir.exists(output_path)) {
    stop("The output path already exists; no database was overwritten.",
         call. = FALSE)
  }
  if (identical(output_path, source_path)) {
    stop("The output path must differ from the source path.", call. = FALSE)
  }

  file_size <- file.info(source_path)$size
  con <- if (quiet) {
    suppressMessages(DBI::dbConnect(duckdb::duckdb(), dbdir = output_path))
  } else {
    DBI::dbConnect(duckdb::duckdb(), dbdir = output_path)
  }
  initialized <- FALSE
  on.exit({
    DBI::dbDisconnect(con)
    if (!initialized) unlink(output_path)
  }, add = TRUE)

  # Initialize once per operation. A retained database always has a metadata
  # row and an attempted-file row, even if the extraction transaction fails.
  mrf_create_tables(con)
  mrf_insert_metadata(con)
  DBI::dbExecute(con, "
    INSERT INTO source_file
      (file_id, file_name, file_size_bytes, sha256, status)
    VALUES (1, ?, ?, NULL, 'failed')",
    params = list(basename(source_path), file_size))
  initialized <- TRUE

  if (!quiet) message("Extracting ", basename(source_path), " to ", output_path)

  DBI::dbBegin(con)
  tryCatch({
    mrf_insert_core(con, source_path, file_size)
    mrf_add_summaries(con)
    mrf_add_diagnostic(con, paste(
      "Stage 3 currently materializes core mrf_file, file_location,",
      "file_npi, service, service_drug, service_code, charge, and",
      "payer_charge fields. Other model fields and four source relations",
      "are not yet extracted; empty relations and NULL values",
      "do not prove source absence. SHA-256 is not yet collected."
    ))
    DBI::dbExecute(con, "UPDATE source_file SET status = 'success' WHERE file_id = 1")
    DBI::dbCommit(con)
  }, error = function(err) {
    # The pre-transaction source_file row still says failed after rollback.
    # Retain that row and one file-wide diagnostic for independent inspection.
    # Keep the persisted message concise and avoid storing the caller's path.
    DBI::dbRollback(con)
    reason <- strsplit(conditionMessage(err), "\n", fixed = TRUE)[[1L]][[1L]]
    reason <- gsub(source_path, basename(source_path), reason, fixed = TRUE)
    mrf_add_diagnostic(con, paste0("Core extraction failed: ", reason))
    if (!quiet) message("Extraction failed; see ", output_path)
    stop("Extraction failed; database retained at ", output_path,
         ": ", conditionMessage(err), call. = FALSE)
  })

  if (!quiet) message("Extraction complete: ", output_path)
  invisible(normalizePath(output_path, mustWork = TRUE))
}
