mrf_source_path <- function(path) {
  if (!is.character(path) || length(path) != 1L || is.na(path) ||
      !nzchar(path) || !file.exists(path) || dir.exists(path)) {
    stop("`path` must name one existing local JSON file.", call. = FALSE)
  }
  normalizePath(path, mustWork = TRUE)
}

#' Extract HPT JSON sources into a DuckDB database
#'
#' Create the documented 16-table database and populate the current Stage 3
#' source subset from one or more local Hospital Price Transparency JSON v3
#' files in the supplied order.
#' This is a working development-stage extraction path, not the complete
#' v0.0.1 extraction scope or a CMS compliance assessment.
#'
#' @param path Nonempty ordered character vector of local JSON file paths.
#'   Each entry is an attempted file, including inaccessible or repeated paths.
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
#' One `database_metadata` row describes the operation. Each input receives
#' its one-based position as `file_id`, even after an earlier failed attempt;
#' repeated paths are separate attempts. `source_file` records each attempted
#' filename, available byte size, and terminal status. SHA-256 collection is
#' not yet implemented. Every successful file has 12 `file_summary` rows with
#' actual materialized counts, including zeros. Failed files have no summaries.
#'
#' Numeric fields use ordinary `DOUBLE` conversion. A present value that
#' cannot be converted to a finite number is stored as `NULL`, with a
#' source-positioned diagnostic; other usable information is retained.
#' Missing optional values do not generate conversion diagnostics. Unequal
#' location-name and address arrays are paired through the longer array, with
#' a `NULL` counterpart and a file-wide observation. Each file is processed
#' in its own transaction. On a genuine file-specific failure, that file has
#' a `failed` source row and diagnostic but no partial source rows or summaries;
#' processing continues with later inputs when the database remains usable.
#' Earlier completed files remain available. A completed operation returns its
#' database path even if some or all attempted files failed. Inspect
#' `source_file` and `diagnostic` for individual outcomes. Database-level
#' failures that prevent safe continuation still raise an error.
#'
#' Reopen a completed result with `DBI::dbConnect(duckdb::duckdb(),
#' dbdir = output, read_only = TRUE)` and disconnect it with
#' `DBI::dbDisconnect()`. The database does not depend on the original R
#' return value or source file after extraction.
#'
#' @return Invisibly, the normalized output database path when the operation
#'   completes, including when individual attempted files failed.
#' @export
mrf_parse <- function(path, output, quiet = FALSE) {
  if (!is.character(path) || length(path) < 1L || anyNA(path) ||
      any(!nzchar(path))) {
    stop("path must be a nonempty character vector of local file paths.",
         call. = FALSE)
  }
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
  # A source that names the output would be replaced by the new database
  # before it could be read. Other missing inputs remain attempted files.
  same_as_output <- vapply(path, function(input) {
    parent <- dirname(input)
    dir.exists(parent) && identical(
      file.path(normalizePath(parent, mustWork = TRUE), basename(input)),
      output_path
    )
  }, logical(1))
  if (any(same_as_output)) {
    stop("The output path must differ from the source path.", call. = FALSE)
  }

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

  # Database-level context is written once. Each attempted-file row is written
  # just before its own transaction so an ordinary rollback cannot remove it.
  mrf_create_tables(con)
  mrf_insert_metadata(con)
  initialized <- TRUE

  total <- length(path)
  if (!quiet) message("Extracting ", total, " source file",
                      if (total == 1L) "" else "s", " to ", output_path)
  successes <- vapply(seq_along(path), function(file_id) {
    mrf_process_file(con, path[[file_id]], file_id, total, quiet)
  }, logical(1))
  if (!quiet) message("Finished: ", sum(successes), " successful, ",
                      sum(!successes), " failed.")
  invisible(normalizePath(output_path, mustWork = TRUE))
}

mrf_process_file <- function(con, path, file_id, total, quiet) {
  file_name <- basename(path)
  file_size <- if (file.exists(path) && !dir.exists(path)) {
    file.info(path)$size
  } else {
    NA_real_
  }
  DBI::dbExecute(con, "
    INSERT INTO source_file
      (file_id, file_name, file_size_bytes, sha256, status)
    VALUES (?, ?, ?, NULL, 'failed')",
    params = list(file_id, file_name, file_size))
  if (!quiet) message("[", file_id, "/", total, "] ", file_name)

  # Each file's source rows, summaries, findings, and success status commit
  # together. The attempted-file row survives a rollback with status failed.
  DBI::dbBegin(con)
  success <- tryCatch({
    source_path <- mrf_source_path(path)
    if (!quiet) message("  Extracting source records...")
    mrf_insert_core(con, source_path, file_size, file_id)
    mrf_add_summaries(con, file_id)
    mrf_add_diagnostic(con, file_id, paste(
      "Stage 3 currently materializes core mrf_file, file_location,",
      "file_npi, service, service_drug, service_code, charge, and",
      "payer_charge fields. Other model fields and four source relations",
      "are not yet extracted; empty relations and NULL values",
      "do not prove source absence. SHA-256 is not yet collected."
    ))
    DBI::dbExecute(con, "
      UPDATE source_file SET status = 'success' WHERE file_id = ?",
      params = list(file_id))
    DBI::dbCommit(con)
    TRUE
  }, error = function(err) {
    tryCatch(DBI::dbRollback(con), error = function(rollback_err) {
      stop("Could not safely roll back file ", file_id, ": ",
           conditionMessage(rollback_err), call. = FALSE)
    })
    reason <- strsplit(conditionMessage(err), "\n", fixed = TRUE)[[1L]][[1L]]
    if (file.exists(path)) {
      reason <- gsub(normalizePath(path, mustWork = TRUE), file_name,
                     reason, fixed = TRUE)
    }
    reason <- gsub(path, file_name, reason, fixed = TRUE)
    mrf_add_diagnostic(con, file_id, paste0("Extraction failed: ", reason))
    if (!quiet) message("  Failed: ", reason)
    FALSE
  })
  if (success && !quiet) message("  Complete.")
  success
}
