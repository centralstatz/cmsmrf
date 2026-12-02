# Used only by package tests and executable documentation. Disable DuckDB's
# automatic extension installation so this probe never requests a download.
mrf_json_available <- function() {
  con <- suppressMessages(DBI::dbConnect(
    duckdb::duckdb(config = list(autoinstall_known_extensions = "false")),
    dbdir = ":memory:"
  ))
  on.exit(DBI::dbDisconnect(con), add = TRUE)
  installed <- DBI::dbGetQuery(con, paste(
    "SELECT installed FROM duckdb_extensions()",
    "WHERE extension_name = 'json'"
  ))
  if (nrow(installed) != 1L || !isTRUE(installed$installed[[1L]])) {
    return(FALSE)
  }
  tryCatch({
    DBI::dbExecute(con, "LOAD json")
    TRUE
  }, error = function(err) FALSE)
}
