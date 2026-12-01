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

  # Stage only the narrow charge grain inside DuckDB. The same projected
  # values feed both materialization and conversion findings without another
  # read of the source JSON or a transfer of records into R.
  DBI::dbExecute(con, sprintf("
    CREATE TEMP TABLE mrf_charge_input AS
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
    SELECT service_id, charge_id, c.setting,
           c.gross_charge AS gross_raw,
           TRY_CAST(c.gross_charge AS DOUBLE) AS gross_value,
           c.discounted_cash AS cash_raw,
           TRY_CAST(c.discounted_cash AS DOUBLE) AS cash_value,
           c.minimum AS minimum_raw,
           TRY_CAST(c.minimum AS DOUBLE) AS minimum_value,
           c.maximum AS maximum_raw,
           TRY_CAST(c.maximum AS DOUBLE) AS maximum_value
    FROM charges", reader(paste0(
      "standard_charge_information:",
      "'STRUCT(standard_charges STRUCT(",
      "setting VARCHAR, gross_charge VARCHAR, discounted_cash VARCHAR,",
      "minimum VARCHAR, maximum VARCHAR)[])[]'"
    ))))

  DBI::dbExecute(con, "
    INSERT INTO charge (
      file_id, service_id, charge_id, setting,
      gross_charge, discounted_cash, minimum, maximum
    )
    SELECT 1, service_id, charge_id, setting,
           CASE WHEN isfinite(gross_value) THEN gross_value END,
           CASE WHEN isfinite(cash_value) THEN cash_value END,
           CASE WHEN isfinite(minimum_value) THEN minimum_value END,
           CASE WHEN isfinite(maximum_value) THEN maximum_value END
    FROM mrf_charge_input")

  # Missing values generate no finding. Failed or non-finite conversions
  # retain the containing charge and receive one source-positioned finding.
  DBI::dbExecute(con, "
    INSERT INTO diagnostic (file_id, diagnostic_id, source_path, message)
    WITH invalid AS (
      SELECT service_id, charge_id, field, raw
      FROM (
        SELECT service_id, charge_id,
               unnest(['gross_charge', 'discounted_cash', 'minimum', 'maximum']) AS field,
               unnest([gross_raw, cash_raw, minimum_raw, maximum_raw]) AS raw,
               unnest([gross_value, cash_value, minimum_value, maximum_value]) AS converted
        FROM mrf_charge_input
      )
      WHERE raw IS NOT NULL AND (converted IS NULL OR NOT isfinite(converted))
    )
    SELECT 1,
           row_number() OVER (ORDER BY service_id, charge_id, field),
           'standard_charge_information[' || service_id ||
             '].standard_charges[' || charge_id || '].' || field,
           'Could not convert source value to a finite numeric value; stored as NULL. Value: ' ||
             left(raw, 80)
    FROM invalid")
  DBI::dbExecute(con, "DROP TABLE mrf_charge_input")

  # Payer terms are a separate source grain. Keep each negotiated form in its
  # own column and preserve the dictionary's count as source text.
  DBI::dbExecute(con, sprintf("
    CREATE TEMP TABLE mrf_payer_input AS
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
    SELECT service_id, charge_id, payer_id,
           p.payer_name, p.plan_name, p.methodology,
           p.standard_charge_dollar AS dollar_raw,
           TRY_CAST(p.standard_charge_dollar AS DOUBLE) AS dollar_value,
           p.standard_charge_percentage AS percentage_raw,
           TRY_CAST(p.standard_charge_percentage AS DOUBLE) AS percentage_value,
           p.standard_charge_algorithm, p.count AS allowed_amount_count
    FROM payers", reader(paste0(
      "standard_charge_information:",
      "'STRUCT(standard_charges STRUCT(payers_information STRUCT(",
      "payer_name VARCHAR, plan_name VARCHAR, methodology VARCHAR,",
      "standard_charge_dollar VARCHAR, standard_charge_percentage VARCHAR,",
      "standard_charge_algorithm VARCHAR, count VARCHAR)[])[])[]'"
    ))))

  DBI::dbExecute(con, "
    INSERT INTO payer_charge (
      file_id, service_id, charge_id, payer_id,
      payer_name, plan_name, methodology,
      standard_charge_dollar, standard_charge_percentage,
      standard_charge_algorithm, allowed_amount_count
    )
    SELECT 1, service_id, charge_id, payer_id,
           payer_name, plan_name, methodology,
           CASE WHEN isfinite(dollar_value) THEN dollar_value END,
           CASE WHEN isfinite(percentage_value) THEN percentage_value END,
           standard_charge_algorithm, allowed_amount_count
    FROM mrf_payer_input")

  DBI::dbExecute(con, "
    INSERT INTO diagnostic (file_id, diagnostic_id, source_path, message)
    WITH invalid AS (
      SELECT service_id, charge_id, payer_id, field, raw
      FROM (
        SELECT service_id, charge_id, payer_id,
               unnest(['standard_charge_dollar', 'standard_charge_percentage']) AS field,
               unnest([dollar_raw, percentage_raw]) AS raw,
               unnest([dollar_value, percentage_value]) AS converted
        FROM mrf_payer_input
      )
      WHERE raw IS NOT NULL AND (converted IS NULL OR NOT isfinite(converted))
    )
    SELECT 1,
           row_number() OVER (ORDER BY service_id, charge_id, payer_id, field) +
             COALESCE((SELECT MAX(diagnostic_id) FROM diagnostic WHERE file_id = 1), 0),
           'standard_charge_information[' || service_id ||
             '].standard_charges[' || charge_id ||
             '].payers_information[' || payer_id || '].' || field,
           'Could not convert source value to a finite numeric value; stored as NULL. Value: ' ||
             left(raw, 80)
    FROM invalid")
  DBI::dbExecute(con, "DROP TABLE mrf_payer_input")
  invisible(NULL)
}
