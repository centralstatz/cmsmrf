# Read only the columns required by each source grain. In particular, never
# stage a whole large JSON root and expand it with json_each(): Stage 2 found
# that route exceeded memory limits on realistic files.
mrf_insert_core <- function(con, path, file_size_bytes) {
  if (file_size_bytes + 1024 > 4294967295) {
    stop("The JSON root is larger than this DuckDB reader limit supports.")
  }
  quoted_path <- DBI::dbQuoteString(con, path)
  object_limit <- format(file_size_bytes + 1024, scientific = FALSE, trim = TRUE)
  reader <- function(columns) {
    paste0(
      "read_json(", quoted_path, ", format='unstructured', ",
      "columns={", columns, "}, maximum_object_size=", object_limit, ")"
    )
  }

  # This is a baseline guard, not the fuller inspection and irregular-source
  # policy planned for later increments. A declared different version cannot
  # silently enter this v3 extraction path.
  version <- DBI::dbGetQuery(con, paste0(
    "SELECT version FROM ", reader("version:'VARCHAR'")
  ))
  if (nrow(version) != 1L || is.na(version$version[[1L]]) ||
      version$version[[1L]] != mrf_specification()$schema_version) {
    stop("The source must be one JSON root declaring HPT version 3.0.0.")
  }

  DBI::dbExecute(con, sprintf("
    INSERT INTO mrf_file (
      file_id, hospital_name, last_updated_on, declared_version,
      license_state, license_number, attestation_text,
      confirm_attestation, attester_name
    )
    SELECT 1, hospital_name, last_updated_on, version,
           license_information.state, license_information.license_number,
           attestation.attestation, attestation.confirm_attestation,
           attestation.attester_name
    FROM %s", reader(paste(
      "hospital_name:'VARCHAR', last_updated_on:'VARCHAR', version:'VARCHAR',",
      "license_information:'STRUCT(state VARCHAR, license_number VARCHAR)',",
      "attestation:'STRUCT(attestation VARCHAR, confirm_attestation BOOLEAN, attester_name VARCHAR)'"
    ))))

  DBI::dbExecute(con, sprintf("
    INSERT INTO service (file_id, service_id, description)
    SELECT 1, service_id, s.description
    FROM (
      SELECT generate_subscripts(standard_charge_information, 1) AS service_id,
             unnest(standard_charge_information) AS s
      FROM %s
    )", reader("standard_charge_information:'STRUCT(description VARCHAR)[]'")))

  # Billing codes and charge contexts are siblings under each service. Expand
  # them separately so no code-to-charge relationship is invented.
  DBI::dbExecute(con, sprintf("
    INSERT INTO service_code (file_id, service_id, code_id, code, code_type)
    WITH services AS (
      SELECT generate_subscripts(standard_charge_information, 1) AS service_id,
             unnest(standard_charge_information) AS s
      FROM %s
    ), codes AS (
      SELECT service_id,
             generate_subscripts(s.code_information, 1) AS code_id,
             unnest(s.code_information) AS k
      FROM services
    )
    SELECT 1, service_id, code_id, k.code, k.type
    FROM codes", reader(paste0(
      "standard_charge_information:",
      "'STRUCT(code_information STRUCT(code VARCHAR, type VARCHAR)[])[]'"
    ))))

  # The projected numeric strings enter a narrow decimal helper. It rejects
  # values outside the physical range, including exponent notation. DuckDB's
  # JSON decoder may already have rounded unusually precise source literals.
  DBI::dbExecute(con, "
    CREATE TEMP MACRO mrf_decimal(value, field) AS
      CASE
        WHEN value IS NULL THEN NULL
        WHEN regexp_full_match(
          value, '^-?(0|[1-9][0-9]{0,19})([.][0-9]{1,18})?$'
        ) AND TRY_CAST(value AS DECIMAL(38,18)) IS NOT NULL
          THEN CAST(value AS DECIMAL(38,18))
        ELSE error('Unrepresentable decimal in ' || field || ': ' || value)
      END")

  DBI::dbExecute(con, sprintf("
    INSERT INTO charge (
      file_id, service_id, charge_id, setting,
      gross_charge, discounted_cash, minimum, maximum
    )
    WITH services AS (
      SELECT generate_subscripts(standard_charge_information, 1) AS service_id,
             unnest(standard_charge_information) AS s
      FROM %s
    ), charges AS (
      SELECT service_id,
             generate_subscripts(s.standard_charges, 1) AS charge_id,
             unnest(s.standard_charges) AS c
      FROM services
    )
    SELECT 1, service_id, charge_id, c.setting,
           mrf_decimal(c.gross_charge, 'charge.gross_charge'),
           mrf_decimal(c.discounted_cash, 'charge.discounted_cash'),
           mrf_decimal(c.minimum, 'charge.minimum'),
           mrf_decimal(c.maximum, 'charge.maximum')
    FROM charges", reader(paste0(
      "standard_charge_information:",
      "'STRUCT(standard_charges STRUCT(",
      "setting VARCHAR, gross_charge VARCHAR, discounted_cash VARCHAR,",
      "minimum VARCHAR, maximum VARCHAR)[])[]'"
    ))))

  DBI::dbExecute(con, sprintf("
    INSERT INTO payer_charge (
      file_id, service_id, charge_id, payer_id,
      payer_name, plan_name, methodology,
      standard_charge_dollar, standard_charge_percentage,
      standard_charge_algorithm, allowed_amount_count
    )
    WITH services AS (
      SELECT generate_subscripts(standard_charge_information, 1) AS service_id,
             unnest(standard_charge_information) AS s
      FROM %s
    ), charges AS (
      SELECT service_id,
             generate_subscripts(s.standard_charges, 1) AS charge_id,
             unnest(s.standard_charges) AS c
      FROM services
    ), payers AS (
      SELECT service_id, charge_id,
             generate_subscripts(c.payers_information, 1) AS payer_id,
             unnest(c.payers_information) AS p
      FROM charges
    )
    SELECT 1, service_id, charge_id, payer_id,
           p.payer_name, p.plan_name, p.methodology,
           mrf_decimal(p.standard_charge_dollar, 'payer_charge.standard_charge_dollar'),
           mrf_decimal(p.standard_charge_percentage, 'payer_charge.standard_charge_percentage'),
           p.standard_charge_algorithm, p.count
    FROM payers", reader(paste0(
      "standard_charge_information:",
      "'STRUCT(standard_charges STRUCT(payers_information STRUCT(",
      "payer_name VARCHAR, plan_name VARCHAR, methodology VARCHAR,",
      "standard_charge_dollar VARCHAR, standard_charge_percentage VARCHAR,",
      "standard_charge_algorithm VARCHAR, count VARCHAR)[])[])[]'"
    ))))
  invisible(NULL)
}
