mrf_source_path <- function(path) {
  if (!is.character(path) || length(path) != 1L || is.na(path) ||
      !nzchar(path) || !file.exists(path) || dir.exists(path)) {
    stop("`path` must name one existing local JSON file.", call. = FALSE)
  }
  normalizePath(path, mustWork = TRUE)
}

# Hash the supplied file directly; digest streams it rather than loading the
# complete JSON source into R. An unavailable fingerprint is not a parsing gate.
mrf_file_sha256 <- function(path) {
  if (!file.exists(path) || dir.exists(path)) return(NA_character_)
  tryCatch(
    digest::digest(path, algo = "sha256", file = TRUE, serialize = FALSE),
    error = function(err) NA_character_
  )
}

#' Extract HPT JSON sources into a DuckDB database
#'
#' Create the documented 16-table database and populate the approved
#' source-derived model from one or more local Hospital Price Transparency JSON v3
#' files in the supplied order.
#' Extraction completion does not establish CMS compliance. The package's
#' initial release remains in development.
#'
#' @param path Nonempty ordered character vector of local JSON file paths.
#'   Each entry is an attempted file, including inaccessible or repeated paths.
#' @param output Path for a new, persistent DuckDB database. An existing file
#'   is never overwritten; its parent directory must exist.
#' @param quiet Set to `TRUE` to suppress start and outcome messages.
#'
#' @details
#' The database has all 16 relations and columns in the
#' [data model][cmsmrf-model]. Extraction populates the approved source fields
#' and relations, including contract provisions, modifier definitions and
#' references, notes, billing class, and historical allowed-amount statistics.
#' One `database_metadata` row describes the operation. Each input receives
#' its one-based position as `file_id`, even after an earlier failed attempt;
#' repeated paths are separate attempts. `source_file` records each attempted
#' filename, available byte size, SHA-256 of its supplied bytes when obtainable,
#' and terminal status. The fingerprint is retained even if extraction fails;
#' it is neither a record key nor a deduplication instruction. An unavailable
#' fingerprint remains `NULL` and does not block otherwise usable extraction.
#' Supplied files are assumed to remain unchanged during processing. Every
#' successful file has 12 `file_summary` rows with actual materialized counts,
#' including zeros. Failed files have no summaries.
#'
#' Numeric fields use ordinary `DOUBLE` conversion. A present value that
#' cannot be converted to a finite number is stored as `NULL`, with a
#' source-positioned diagnostic; other usable information is retained.
#' Missing optional values do not generate conversion diagnostics. Unequal
#' location-name and address arrays are paired through the longer array, with
#' a `NULL` counterpart and a file-wide observation. Unresolved modifier
#' references and unavailable fingerprints also produce concise findings.
#' A successful file can have no diagnostic rows; that does not certify CMS
#' conformance. Each file is processed in its own transaction. On a genuine
#' file-specific failure, that file has a `failed` source row and diagnostic
#' but no partial source rows or summaries;
#' processing continues with later inputs when the database remains usable.
#' Earlier completed files remain available. A completed operation returns its
#' database path even if some or all attempted files failed. Inspect
#' `source_file` and `diagnostic` for individual outcomes. Database-level
#' failures that prevent safe continuation still raise an error.
#' The projected DuckDB JSON reader sets its object-size bound from the source
#' byte size and refuses a bound above 4,294,967,295 bytes. This guard does not
#' establish that every smaller file can be processed; memory and disk needs
#' depend on its structure and the operating environment.
#' Reading JSON requires DuckDB's JSON extension. DuckDB manages extension
#' loading; if the extension is unavailable, install it once for your DuckDB
#' version with `INSTALL json` in a DuckDB connection. See the Getting Started
#' vignette for the setup procedure. A compatible installed extension allows
#' local extraction without a network connection.
#'
#' Reopen a completed result with `DBI::dbConnect(duckdb::duckdb(),
#' dbdir = output, read_only = TRUE)` and disconnect it with
#' `DBI::dbDisconnect()`. The database does not depend on the original R
#' return value or source file after extraction.
#'
#' @return Invisibly, the normalized output database path when the operation
#'   completes, including when individual attempted files failed.
#' @seealso [mrf_example()] for a complete executable bundled-source workflow,
#'   and [the data model][cmsmrf-model] for relation and field definitions.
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
  fingerprint <- mrf_file_sha256(path)
  DBI::dbExecute(con, "
    INSERT INTO source_file
      (file_id, file_name, file_size_bytes, sha256, status)
    VALUES (?, ?, ?, ?, 'failed')",
    params = list(file_id, file_name, file_size, fingerprint))
  if (!quiet) message("[", file_id, "/", total, "] ", file_name)

  # Each file's source rows, summaries, findings, and success status commit
  # together. The attempted-file row survives a rollback with status failed.
  DBI::dbBegin(con)
  success <- tryCatch({
    source_path <- mrf_source_path(path)
    if (!quiet) message("  Extracting source records...")
    mrf_insert_core(con, source_path, file_size, file_id)
    mrf_add_summaries(con, file_id)
    if (is.na(fingerprint)) {
      mrf_add_diagnostic(con, file_id,
        "SHA-256 fingerprint was unavailable; source records were retained.")
    }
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
    # The path may have changed since extraction began; formatting the finding
    # must not require it to resolve again.
    if (file.exists(path)) {
      reason <- gsub(normalizePath(path, mustWork = FALSE), file_name,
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
