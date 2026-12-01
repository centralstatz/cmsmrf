# Increment 2.2 experiment. Run with:
# Rscript dev/processing-feasibility.R examples|large OUTPUT.duckdb INPUT.json [INPUT.json ...]
# This samples model grains and fields; it is not the package extractor.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 3L || !args[[1L]] %in% c("examples", "large")) {
  stop("Usage: Rscript dev/processing-feasibility.R examples|large OUTPUT.duckdb INPUT.json [INPUT.json ...]")
}
mode <- args[[1L]]
database <- normalizePath(args[[2L]], mustWork = FALSE)
inputs <- normalizePath(args[-(1:2)], mustWork = TRUE)
if (file.exists(database)) stop("Output database already exists: ", database)

started <- Sys.time()
con <- DBI::dbConnect(duckdb::duckdb(), dbdir = database)
on.exit(DBI::dbDisconnect(con), add = TRUE)
memory_limit <- Sys.getenv("CMSMRF_PROBE_MEMORY_LIMIT", "2GB")
DBI::dbExecute(con, paste0("SET memory_limit = ", DBI::dbQuoteString(con, memory_limit)))
# DuckDB may spill temporary relations here; the caller measures the directory.
temp_dir <- paste0(database, ".tmp")
dir.create(temp_dir)
DBI::dbExecute(con, paste0("SET temp_directory = ", DBI::dbQuoteString(con, temp_dir)))

DBI::dbExecute(con, "CREATE TABLE probe_file (file_id INTEGER, filename VARCHAR, hospital_name VARCHAR, declared_version VARCHAR)")
DBI::dbExecute(con, "CREATE TABLE probe_service (file_id INTEGER, service_id INTEGER, description VARCHAR)")
DBI::dbExecute(con, "CREATE TABLE probe_charge (file_id INTEGER, service_id INTEGER, charge_id INTEGER, setting VARCHAR, gross_charge DECIMAL(24,4), discounted_cash DECIMAL(24,4))")

if (mode == "examples") {
  DBI::dbExecute(con, "CREATE TABLE probe_service_code (file_id INTEGER, service_id INTEGER, code_id INTEGER, code VARCHAR, code_type VARCHAR)")
  DBI::dbExecute(con, "CREATE TABLE probe_service_drug (file_id INTEGER, service_id INTEGER, drug_unit DECIMAL(24,4), drug_type VARCHAR)")
  DBI::dbExecute(con, "CREATE TABLE probe_payer_charge (file_id INTEGER, service_id INTEGER, charge_id INTEGER, payer_id INTEGER, payer_name VARCHAR, standard_charge_dollar DECIMAL(24,4), standard_charge_percentage DECIMAL(24,4), standard_charge_algorithm VARCHAR, allowed_amount_count VARCHAR)")
  DBI::dbExecute(con, "CREATE TABLE probe_file_location (file_id INTEGER, location_id INTEGER, location_name VARCHAR, hospital_address VARCHAR)")
  DBI::dbExecute(con, "CREATE TABLE probe_contract_provision (file_id INTEGER, provision_id INTEGER, payer_name VARCHAR, provisions VARCHAR)")
  DBI::dbExecute(con, "CREATE TABLE probe_modifier (file_id INTEGER, modifier_id INTEGER, modifier_code VARCHAR, description VARCHAR)")
  DBI::dbExecute(con, "CREATE TABLE probe_charge_modifier (file_id INTEGER, service_id INTEGER, charge_id INTEGER, modifier_ref_id INTEGER, modifier_code VARCHAR, modifier_id INTEGER)")
}

for (i in seq_along(inputs)) {
  path <- inputs[[i]]
  bytes <- file.info(path)$size
  # The reader's default 16 MiB object limit is too small for large HPT roots.
  if (bytes + 1024 > .Machine$integer.max) stop("Probe does not support objects above the R integer limit")
  quoted_path <- DBI::dbQuoteString(con, path)
  cat("Start", i, basename(path), "bytes", bytes, "at", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z"), "\n")
  flush.console()
  max_object <- bytes + 1024
  # Project only the fields needed for each grain. Keeping the entire large
  # root JSON in a temporary table caused an out-of-memory error in this probe.
  DBI::dbExecute(con, sprintf(
    "INSERT INTO probe_file SELECT %d, %s, hospital_name, version FROM read_json(%s, columns={hospital_name:'VARCHAR', version:'VARCHAR'}, format='unstructured', maximum_object_size=%d)",
    i, DBI::dbQuoteString(con, basename(path)), quoted_path, max_object
  ))
  if (DBI::dbGetQuery(con, sprintf("SELECT count(*) n FROM probe_file WHERE file_id=%d", i))$n != 1L) {
    stop("Input did not yield exactly one root object: ", path)
  }
  DBI::dbExecute(con, sprintf(
    "INSERT INTO probe_service SELECT %d, service_id, s.description FROM (SELECT generate_subscripts(standard_charge_information,1) AS service_id, unnest(standard_charge_information) AS s FROM read_json(%s, columns={standard_charge_information:'STRUCT(description VARCHAR)[]'}, format='unstructured', maximum_object_size=%d))",
    i, quoted_path, max_object
  ))
  DBI::dbExecute(con, sprintf(
    "INSERT INTO probe_charge WITH services AS (SELECT generate_subscripts(standard_charge_information,1) AS service_id, unnest(standard_charge_information) AS s FROM read_json(%s, columns={standard_charge_information:'STRUCT(standard_charges STRUCT(setting VARCHAR, gross_charge DECIMAL(24,4), discounted_cash DECIMAL(24,4))[])[]'}, format='unstructured', maximum_object_size=%d)), charges AS (SELECT service_id, generate_subscripts(s.standard_charges,1) AS charge_id, unnest(s.standard_charges) AS c FROM services) SELECT %d, service_id, charge_id, c.setting, c.gross_charge, c.discounted_cash FROM charges",
    quoted_path, max_object, i
  ))

  if (mode == "examples") {
    # Small examples also exercise optional fields and independent sibling
    # expansion using JSON values; this stage is deliberately partial.
    DBI::dbExecute(con, sprintf(
      "CREATE TEMP TABLE probe_root AS SELECT %d::INTEGER AS file_id, json AS doc FROM read_json_objects(%s, format='unstructured', maximum_object_size=%d)",
      i, quoted_path, max_object
    ))
    DBI::dbExecute(con, "INSERT INTO probe_service_code SELECT r.file_id, CAST(s.key AS INTEGER)+1, CAST(k.key AS INTEGER)+1, json_extract_string(k.value, '$.code'), json_extract_string(k.value, '$.type') FROM probe_root r, LATERAL json_each(r.doc, '$.standard_charge_information') s, LATERAL json_each(s.value, '$.code_information') k")
    DBI::dbExecute(con, "INSERT INTO probe_service_drug SELECT r.file_id, CAST(s.key AS INTEGER)+1, TRY_CAST(json_extract_string(s.value, '$.drug_information.unit') AS DECIMAL(24,4)), json_extract_string(s.value, '$.drug_information.type') FROM probe_root r, LATERAL json_each(r.doc, '$.standard_charge_information') s WHERE json_type(s.value, '$.drug_information') = 'OBJECT'")
    DBI::dbExecute(con, "INSERT INTO probe_payer_charge SELECT r.file_id, CAST(s.key AS INTEGER)+1, CAST(c.key AS INTEGER)+1, CAST(p.key AS INTEGER)+1, json_extract_string(p.value, '$.payer_name'), TRY_CAST(json_extract_string(p.value, '$.standard_charge_dollar') AS DECIMAL(24,4)), TRY_CAST(json_extract_string(p.value, '$.standard_charge_percentage') AS DECIMAL(24,4)), json_extract_string(p.value, '$.standard_charge_algorithm'), json_extract_string(p.value, '$.count') FROM probe_root r, LATERAL json_each(r.doc, '$.standard_charge_information') s, LATERAL json_each(s.value, '$.standard_charges') c, LATERAL json_each(c.value, '$.payers_information') p")
    DBI::dbExecute(con, "INSERT INTO probe_file_location WITH names AS (SELECT r.file_id, CAST(n.key AS INTEGER)+1 AS location_id, json_extract_string(n.value, '$') AS location_name FROM probe_root r, LATERAL json_each(r.doc, '$.location_name') n), addresses AS (SELECT r.file_id, CAST(a.key AS INTEGER)+1 AS location_id, json_extract_string(a.value, '$') AS hospital_address FROM probe_root r, LATERAL json_each(r.doc, '$.hospital_address') a) SELECT coalesce(n.file_id,a.file_id), coalesce(n.location_id,a.location_id), n.location_name, a.hospital_address FROM names n FULL JOIN addresses a USING (file_id,location_id)")
    DBI::dbExecute(con, "INSERT INTO probe_contract_provision SELECT r.file_id, CAST(p.key AS INTEGER)+1, json_extract_string(p.value, '$.payer_name'), json_extract_string(p.value, '$.provisions') FROM probe_root r, LATERAL json_each(r.doc, '$.general_contract_provisions') p")
    DBI::dbExecute(con, "INSERT INTO probe_modifier SELECT r.file_id, CAST(m.key AS INTEGER)+1, json_extract_string(m.value, '$.code'), json_extract_string(m.value, '$.description') FROM probe_root r, LATERAL json_each(r.doc, '$.modifier_information') m")
    DBI::dbExecute(con, "INSERT INTO probe_charge_modifier WITH refs AS (SELECT r.file_id, CAST(s.key AS INTEGER)+1 AS service_id, CAST(c.key AS INTEGER)+1 AS charge_id, CAST(m.key AS INTEGER)+1 AS modifier_ref_id, json_extract_string(m.value, '$') AS modifier_code FROM probe_root r, LATERAL json_each(r.doc, '$.standard_charge_information') s, LATERAL json_each(s.value, '$.standard_charges') c, LATERAL json_each(c.value, '$.modifier_code') m), unique_mod AS (SELECT file_id, modifier_code, min(modifier_id) AS modifier_id FROM probe_modifier GROUP BY 1,2 HAVING count(*)=1) SELECT refs.*, unique_mod.modifier_id FROM refs LEFT JOIN unique_mod USING (file_id,modifier_code)")
    DBI::dbExecute(con, "DROP TABLE probe_root")
  }
  counts <- DBI::dbGetQuery(con, sprintf("SELECT (SELECT count(*) FROM probe_service WHERE file_id=%d) AS services, (SELECT count(*) FROM probe_charge WHERE file_id=%d) AS charges", i, i))
  cat("Done", i, "services", counts$services, "charges", counts$charges, "elapsed_seconds", round(as.numeric(difftime(Sys.time(), started, units="secs")), 2), "\n")
  flush.console()
}
DBI::dbDisconnect(con)
cat("Database", database, "bytes", file.info(database)$size, "elapsed_seconds", round(as.numeric(difftime(Sys.time(), started, units="secs")), 2), "\n")
