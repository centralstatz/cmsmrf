#' Locate bundled fictional HPT JSON examples
#'
#' Return paths to the two fictional hospital MRFs bundled with `cmsmrf` for
#' learning and experimentation. They do not describe real hospital prices or
#' contracts, and they do not cover every possible CMS source structure.
#'
#' @param name `NULL` for both examples, or exactly `"basic"` or `"detailed"` for
#'   one example. Names are case-sensitive; aliases and partial names are not
#'   accepted.
#'
#' @details
#' `"basic"` is a small, readable disclosure showing hospital context,
#' services, billing codes, charges, and negotiated dollar amounts. It is
#' useful for tracing source values into extracted records. `"detailed"`
#' shows broader source structure: repeated service records, multiple codes
#' and charges, drug information, modifiers, contract provisions, percentage
#' and algorithm negotiated terms, and historical allowed-amount information.
#' Use these paths directly with [mrf_inspect()] and [mrf_parse()]. The full
#' relational contract is in [the data-model vignette][cmsmrf-model].
#'
#' @return A visible named character vector of installed, readable JSON paths.
#'   `mrf_example()` returns `basic` then `detailed`; selection returns one
#'   named path. An invalid `name` or missing installed resource raises an
#'   error.
#'
#' @examples
#' # Find both bundled sources, then select and inspect one.
#' paths <- mrf_example()
#' paths
#' mrf_example("detailed")
#' if (cmsmrf:::mrf_json_available()) {
#' mrf_inspect(mrf_example("detailed"))
#'
#' # Extract both sources to a temporary, persistent DuckDB database.
#' database <- tempfile(fileext = ".duckdb")
#' mrf_parse(paths, database, quiet = TRUE)
#'
#' # Reopen independently to inspect relations, records, and outcomes.
#' con <- DBI::dbConnect(duckdb::duckdb(), dbdir = database, read_only = TRUE)
#' DBI::dbListTables(con)
#' DBI::dbGetQuery(con, "SELECT file_id, hospital_name FROM mrf_file ORDER BY file_id")
#' DBI::dbGetQuery(con, paste0(
#'   "SELECT file_id, service_id, description FROM service ",
#'   "ORDER BY file_id, service_id LIMIT 6"
#' ))
#' DBI::dbGetQuery(con, "SELECT file_id, status FROM source_file ORDER BY file_id")
#' DBI::dbGetQuery(con, paste0(
#'   "SELECT file_id, row_count FROM file_summary ",
#'   "WHERE relation_name = 'service' ORDER BY file_id"
#' ))
#' DBI::dbDisconnect(con)
#' unlink(database)
#' }
#'
#' @export
mrf_example <- function(name = NULL) {
  files <- c(basic = "hospital-basic.json", detailed = "hospital-detailed.json")
  if (is.null(name)) {
    name <- names(files)
  } else if (!is.character(name) || length(name) != 1L || is.na(name) ||
             !name %in% names(files)) {
    stop('`name` must be NULL or one of "basic", "detailed".', call. = FALSE)
  }

  paths <- vapply(name, function(item) {
    system.file("examples", files[[item]], package = "cmsmrf")
  }, character(1), USE.NAMES = FALSE)
  names(paths) <- name
  if (any(!nzchar(paths)) || any(file.access(paths, 4L) != 0L)) {
    stop("A bundled example file is missing or unreadable in the installed package.",
         call. = FALSE)
  }
  paths
}
