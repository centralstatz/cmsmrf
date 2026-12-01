# The documented data model is the authority for these ordinary DuckDB tables.
# Physical keys enforce source occurrence identity and parent relationships;
# nullable source columns remain nullable so later stages can report irregular
# disclosures without inventing values.
mrf_create_tables <- function(con) {
  DBI::dbExecute(con, "
    CREATE TABLE database_metadata (
      created_at TIMESTAMPTZ NOT NULL,
      package_version VARCHAR NOT NULL,
      specification_family VARCHAR NOT NULL,
      specification_format VARCHAR NOT NULL,
      schema_version VARCHAR NOT NULL,
      dictionary_version VARCHAR NOT NULL,
      reference_date DATE NOT NULL,
      repository_url VARCHAR NOT NULL,
      repository_commit VARCHAR NOT NULL,
      schema_url VARCHAR NOT NULL,
      dictionary_url VARCHAR NOT NULL
    )")
  DBI::dbExecute(con, "
    CREATE TABLE source_file (
      file_id INTEGER PRIMARY KEY,
      file_name VARCHAR NOT NULL,
      file_size_bytes BIGINT,
      sha256 VARCHAR,
      status VARCHAR NOT NULL CHECK (status IN ('success', 'failed'))
    )")
  DBI::dbExecute(con, "
    CREATE TABLE file_summary (
      file_id INTEGER NOT NULL REFERENCES source_file(file_id),
      relation_name VARCHAR NOT NULL,
      row_count BIGINT NOT NULL CHECK (row_count >= 0),
      PRIMARY KEY (file_id, relation_name)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE diagnostic (
      file_id INTEGER NOT NULL REFERENCES source_file(file_id),
      diagnostic_id INTEGER NOT NULL,
      source_path VARCHAR,
      message VARCHAR NOT NULL,
      PRIMARY KEY (file_id, diagnostic_id)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE mrf_file (
      file_id INTEGER PRIMARY KEY REFERENCES source_file(file_id),
      hospital_name VARCHAR,
      last_updated_on VARCHAR,
      declared_version VARCHAR,
      license_state VARCHAR,
      license_number VARCHAR,
      attestation_text VARCHAR,
      confirm_attestation BOOLEAN,
      attester_name VARCHAR,
      financial_aid_policy VARCHAR
    )")
  DBI::dbExecute(con, "
    CREATE TABLE file_location (
      file_id INTEGER NOT NULL REFERENCES mrf_file(file_id),
      location_id INTEGER NOT NULL,
      location_name VARCHAR,
      hospital_address VARCHAR,
      PRIMARY KEY (file_id, location_id)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE file_npi (
      file_id INTEGER NOT NULL REFERENCES mrf_file(file_id),
      npi_id INTEGER NOT NULL,
      type_2_npi VARCHAR,
      PRIMARY KEY (file_id, npi_id)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE contract_provision (
      file_id INTEGER NOT NULL REFERENCES mrf_file(file_id),
      provision_id INTEGER NOT NULL,
      payer_name VARCHAR,
      plan_name VARCHAR,
      provisions VARCHAR,
      PRIMARY KEY (file_id, provision_id)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE service (
      file_id INTEGER NOT NULL REFERENCES mrf_file(file_id),
      service_id INTEGER NOT NULL,
      description VARCHAR,
      PRIMARY KEY (file_id, service_id)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE service_drug (
      file_id INTEGER NOT NULL,
      service_id INTEGER NOT NULL,
      drug_unit DOUBLE,
      drug_type VARCHAR,
      PRIMARY KEY (file_id, service_id),
      FOREIGN KEY (file_id, service_id) REFERENCES service(file_id, service_id)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE service_code (
      file_id INTEGER NOT NULL,
      service_id INTEGER NOT NULL,
      code_id INTEGER NOT NULL,
      code VARCHAR,
      code_type VARCHAR,
      PRIMARY KEY (file_id, service_id, code_id),
      FOREIGN KEY (file_id, service_id) REFERENCES service(file_id, service_id)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE charge (
      file_id INTEGER NOT NULL,
      service_id INTEGER NOT NULL,
      charge_id INTEGER NOT NULL,
      setting VARCHAR,
      gross_charge DOUBLE,
      discounted_cash DOUBLE,
      minimum DOUBLE,
      maximum DOUBLE,
      additional_generic_notes VARCHAR,
      billing_class VARCHAR,
      PRIMARY KEY (file_id, service_id, charge_id),
      FOREIGN KEY (file_id, service_id) REFERENCES service(file_id, service_id)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE modifier (
      file_id INTEGER NOT NULL REFERENCES mrf_file(file_id),
      modifier_id INTEGER NOT NULL,
      modifier_code VARCHAR,
      description VARCHAR,
      setting VARCHAR,
      PRIMARY KEY (file_id, modifier_id)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE charge_modifier (
      file_id INTEGER NOT NULL,
      service_id INTEGER NOT NULL,
      charge_id INTEGER NOT NULL,
      modifier_ref_id INTEGER NOT NULL,
      modifier_code VARCHAR,
      modifier_id INTEGER,
      PRIMARY KEY (file_id, service_id, charge_id, modifier_ref_id),
      FOREIGN KEY (file_id, service_id, charge_id)
        REFERENCES charge(file_id, service_id, charge_id),
      FOREIGN KEY (file_id, modifier_id) REFERENCES modifier(file_id, modifier_id)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE payer_charge (
      file_id INTEGER NOT NULL,
      service_id INTEGER NOT NULL,
      charge_id INTEGER NOT NULL,
      payer_id INTEGER NOT NULL,
      payer_name VARCHAR,
      plan_name VARCHAR,
      methodology VARCHAR,
      standard_charge_dollar DOUBLE,
      standard_charge_percentage DOUBLE,
      standard_charge_algorithm VARCHAR,
      median_amount DOUBLE,
      percentile_10_amount DOUBLE,
      percentile_90_amount DOUBLE,
      allowed_amount_count VARCHAR,
      additional_payer_notes VARCHAR,
      PRIMARY KEY (file_id, service_id, charge_id, payer_id),
      FOREIGN KEY (file_id, service_id, charge_id)
        REFERENCES charge(file_id, service_id, charge_id)
    )")
  DBI::dbExecute(con, "
    CREATE TABLE modifier_payer (
      file_id INTEGER NOT NULL,
      modifier_id INTEGER NOT NULL,
      modifier_payer_id INTEGER NOT NULL,
      payer_name VARCHAR,
      plan_name VARCHAR,
      description VARCHAR,
      PRIMARY KEY (file_id, modifier_id, modifier_payer_id),
      FOREIGN KEY (file_id, modifier_id) REFERENCES modifier(file_id, modifier_id)
    )")
  invisible(NULL)
}

mrf_insert_metadata <- function(con) {
  reference <- mrf_specification()
  DBI::dbExecute(con, "
    INSERT INTO database_metadata
      (created_at, package_version, specification_family,
       specification_format, schema_version, dictionary_version,
       reference_date, repository_url, repository_commit,
       schema_url, dictionary_url)
    VALUES (current_timestamp, ?, ?, ?, ?, ?, CAST(? AS DATE), ?, ?, ?, ?)",
    params = list(
      as.character(utils::packageVersion("cmsmrf")),
      reference$family, reference$format, reference$schema_version,
      reference$dictionary_version, reference$reference_date,
      reference$repository_url, reference$repository_commit,
      reference$schema_url, reference$dictionary_url
    ))
  invisible(NULL)
}

mrf_add_diagnostic <- function(con, file_id, message) {
  DBI::dbExecute(con, "
    INSERT INTO diagnostic (file_id, diagnostic_id, source_path, message)
    SELECT ?, COALESCE(MAX(diagnostic_id), 0) + 1, NULL, ?
    FROM diagnostic WHERE file_id = ?",
    params = list(file_id, message, file_id))
  invisible(NULL)
}

mrf_add_summaries <- function(con, file_id) {
  # A zero here is an actual materialized row count, not a claim of source
  # absence. The file-wide coverage diagnostic explains the current limits.
  relations <- c(
    "mrf_file", "file_location", "file_npi", "contract_provision",
    "service", "service_drug", "service_code", "charge",
    "charge_modifier", "payer_charge", "modifier", "modifier_payer"
  )
  for (relation in relations) {
    table <- DBI::dbQuoteIdentifier(con, relation)
    sql <- paste0(
      "INSERT INTO file_summary (file_id, relation_name, row_count) ",
      "SELECT ?, ?, COUNT(*) FROM ", table, " WHERE file_id = ?"
    )
    DBI::dbExecute(con, sql, params = list(file_id, relation, file_id))
  }
  invisible(NULL)
}
