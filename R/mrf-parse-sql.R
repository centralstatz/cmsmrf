# Read only the columns required by each source grain. In particular, never
# stage a whole large JSON root and expand it with json_each(): Stage 2 found
# that route exceeded memory limits on realistic files.
mrf_json_reader <- function(con, path, file_size_bytes) {
  if (is.na(file_size_bytes) || file_size_bytes + 1024 > 4294967295) {
    stop("The JSON root size cannot be read by this DuckDB reader.")
  }
  quoted_path <- DBI::dbQuoteString(con, path)
  object_limit <- format(file_size_bytes + 1024, scientific = FALSE, trim = TRUE)
  function(columns) {
    paste0(
      "read_json(", quoted_path, ", format='unstructured', ",
      "columns={", columns, "}, maximum_object_size=", object_limit, ")"
    )
  }
}

# Both public paths read root context from one projected native JSON query.
# Inspection asks for small source counts; extraction asks for root attributes.
mrf_root_context <- function(con, reader, inspection = FALSE) {
  base <- "hospital_name:'VARCHAR',last_updated_on:'VARCHAR',version:'VARCHAR'"
  if (inspection) {
    columns <- paste0(base, ",",
      "location_name:'VARCHAR[]',hospital_address:'VARCHAR[]',",
      "type_2_npi:'VARCHAR[]',",
      "standard_charge_information:'STRUCT(description VARCHAR)[]',",
      "financial_aid_policy:'VARCHAR',",
      "general_contract_provisions:'STRUCT(payer_name VARCHAR)[]',",
      "modifier_information:'STRUCT(code VARCHAR)[]'")
    return(DBI::dbGetQuery(con, paste0("
      SELECT hospital_name, last_updated_on, version,
             COALESCE(array_length(location_name), 0) AS location_name_count,
             COALESCE(array_length(hospital_address), 0) AS hospital_address_count,
             COALESCE(array_length(type_2_npi), 0) AS type_2_npi_count,
             COALESCE(array_length(standard_charge_information), 0) AS service_count,
             financial_aid_policy IS NOT NULL AS has_financial_aid_policy,
             general_contract_provisions IS NOT NULL AS has_contract_provisions,
             modifier_information IS NOT NULL AS has_modifiers
      FROM ", reader(columns))))
  }
  columns <- paste0(base, ",",
    "license_information:'STRUCT(state VARCHAR, license_number VARCHAR)',",
    "attestation:'STRUCT(attestation VARCHAR, confirm_attestation BOOLEAN, attester_name VARCHAR)',",
    "financial_aid_policy:'VARCHAR'")
  DBI::dbGetQuery(con, paste0("
    SELECT hospital_name, last_updated_on, version,
           license_information.state AS license_state,
           license_information.license_number AS license_number,
           attestation.attestation AS attestation_text,
           attestation.confirm_attestation AS confirm_attestation,
           attestation.attester_name AS attester_name,
           financial_aid_policy
    FROM ", reader(columns)))
}

mrf_insert_core <- function(con, path, file_size_bytes, file_id) {
  reader <- mrf_json_reader(con, path, file_size_bytes)

  # The supported source structure is the extraction input contract. This
  # narrow version gate keeps a declared different version out of the v3 path;
  # it does not assess the source against other CMS requirements.
  root <- mrf_root_context(con, reader)
  if (nrow(root) != 1L || is.na(root$version[[1L]]) ||
      root$version[[1L]] != mrf_specification()$schema_version) {
    stop("The source must be one JSON root declaring HPT version 3.0.0.")
  }
  DBI::dbExecute(con, "
    INSERT INTO mrf_file (
      file_id, hospital_name, last_updated_on, declared_version,
      license_state, license_number, attestation_text,
      confirm_attestation, attester_name, financial_aid_policy
    )
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
    params = c(list(file_id), unname(lapply(root[c(
      "hospital_name", "last_updated_on", "version", "license_state",
      "license_number", "attestation_text", "confirm_attestation",
      "attester_name", "financial_aid_policy"
    )], `[[`, 1L))))

  mrf_insert_file_context(con, reader, file_id)
  mrf_insert_contract_provision(con, reader, file_id)
  mrf_insert_modifier(con, reader, file_id)

  DBI::dbExecute(con, sprintf("
    INSERT INTO service (file_id, service_id, description)
    SELECT %d, service_id, s.description
    FROM (
      SELECT generate_subscripts(standard_charge_information, 1) AS service_id,
             unnest(standard_charge_information) AS s
      FROM %s
    )", file_id,
    reader("standard_charge_information:'STRUCT(description VARCHAR)[]'")))

  mrf_insert_drug(con, reader, file_id)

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
    SELECT %d, service_id, code_id, k.code, k.type
    FROM codes", reader(paste0(
      "standard_charge_information:",
      "'STRUCT(code_information STRUCT(code VARCHAR, type VARCHAR)[])[]'"
    )), file_id))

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
           c.additional_generic_notes, c.billing_class, c.modifier_code,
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
      "minimum VARCHAR, maximum VARCHAR,",
      "additional_generic_notes VARCHAR, billing_class VARCHAR,",
      "modifier_code VARCHAR[])[])[]'"
    ))))

  DBI::dbExecute(con, sprintf("
    INSERT INTO charge (
      file_id, service_id, charge_id, setting,
      gross_charge, discounted_cash, minimum, maximum,
      additional_generic_notes, billing_class
    )
    SELECT %d, service_id, charge_id, setting,
           CASE WHEN isfinite(gross_value) THEN gross_value END,
           CASE WHEN isfinite(cash_value) THEN cash_value END,
           CASE WHEN isfinite(minimum_value) THEN minimum_value END,
           CASE WHEN isfinite(maximum_value) THEN maximum_value END,
           additional_generic_notes, billing_class
    FROM mrf_charge_input", file_id))

  # Missing values generate no finding. Failed or non-finite conversions
  # retain the containing charge and receive one source-positioned finding.
  DBI::dbExecute(con, sprintf("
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
    SELECT %d,
           row_number() OVER (ORDER BY service_id, charge_id, field) +
             COALESCE((SELECT MAX(diagnostic_id) FROM diagnostic WHERE file_id = %d), 0),
           'standard_charge_information[' || service_id ||
             '].standard_charges[' || charge_id || '].' || field,
           'Could not convert source value to a finite numeric value; stored as NULL. Value: ' ||
             left(raw, 80)
    FROM invalid", file_id, file_id))
  mrf_insert_charge_modifier(con, file_id)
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
           p.standard_charge_algorithm,
           p.median_amount AS median_raw,
           TRY_CAST(p.median_amount AS DOUBLE) AS median_value,
           p.\"10th_percentile\" AS percentile_10_raw,
           TRY_CAST(p.\"10th_percentile\" AS DOUBLE) AS percentile_10_value,
           p.\"90th_percentile\" AS percentile_90_raw,
           TRY_CAST(p.\"90th_percentile\" AS DOUBLE) AS percentile_90_value,
           p.count AS allowed_amount_count, p.additional_payer_notes
    FROM payers", reader(paste0(
      "standard_charge_information:",
      "'STRUCT(standard_charges STRUCT(payers_information STRUCT(",
      "payer_name VARCHAR, plan_name VARCHAR, methodology VARCHAR,",
      "standard_charge_dollar VARCHAR, standard_charge_percentage VARCHAR,",
      "standard_charge_algorithm VARCHAR, median_amount VARCHAR,",
      "\"10th_percentile\" VARCHAR, \"90th_percentile\" VARCHAR,",
      "count VARCHAR, additional_payer_notes VARCHAR)[])[])[]'"
    ))))

  DBI::dbExecute(con, sprintf("
    INSERT INTO payer_charge (
      file_id, service_id, charge_id, payer_id,
      payer_name, plan_name, methodology,
      standard_charge_dollar, standard_charge_percentage,
      standard_charge_algorithm, median_amount,
      percentile_10_amount, percentile_90_amount,
      allowed_amount_count, additional_payer_notes
    )
    SELECT %d, service_id, charge_id, payer_id,
           payer_name, plan_name, methodology,
           CASE WHEN isfinite(dollar_value) THEN dollar_value END,
           CASE WHEN isfinite(percentage_value) THEN percentage_value END,
           standard_charge_algorithm,
           CASE WHEN isfinite(median_value) THEN median_value END,
           CASE WHEN isfinite(percentile_10_value) THEN percentile_10_value END,
           CASE WHEN isfinite(percentile_90_value) THEN percentile_90_value END,
           allowed_amount_count, additional_payer_notes
    FROM mrf_payer_input", file_id))

  DBI::dbExecute(con, sprintf("
    INSERT INTO diagnostic (file_id, diagnostic_id, source_path, message)
    WITH invalid AS (
      SELECT service_id, charge_id, payer_id, field, raw
      FROM (
        SELECT service_id, charge_id, payer_id,
               unnest(['standard_charge_dollar', 'standard_charge_percentage',
                       'median_amount', '10th_percentile', '90th_percentile']) AS field,
               unnest([dollar_raw, percentage_raw, median_raw,
                       percentile_10_raw, percentile_90_raw]) AS raw,
               unnest([dollar_value, percentage_value, median_value,
                       percentile_10_value, percentile_90_value]) AS converted
        FROM mrf_payer_input
      )
      WHERE raw IS NOT NULL AND (converted IS NULL OR NOT isfinite(converted))
    )
    SELECT %d,
           row_number() OVER (ORDER BY service_id, charge_id, payer_id, field) +
             COALESCE((SELECT MAX(diagnostic_id) FROM diagnostic WHERE file_id = %d), 0),
           'standard_charge_information[' || service_id ||
             '].standard_charges[' || charge_id ||
             '].payers_information[' || payer_id || '].' || field,
           'Could not convert source value to a finite numeric value; stored as NULL. Value: ' ||
             left(raw, 80)
    FROM invalid", file_id, file_id))
  DBI::dbExecute(con, "DROP TABLE mrf_payer_input")
  invisible(NULL)
}

# Dictionary-defined root provisions are separate occurrences, not joins to
# payer terms with matching labels.
mrf_insert_contract_provision <- function(con, reader, file_id) {
  DBI::dbExecute(con, sprintf("
    INSERT INTO contract_provision
      (file_id, provision_id, payer_name, plan_name, provisions)
    WITH provisions AS (
      SELECT generate_subscripts(general_contract_provisions, 1) AS provision_id,
             unnest(general_contract_provisions) AS p
      FROM %s
    )
    SELECT %d, provision_id, p.payer_name, p.plan_name, p.provisions
    FROM provisions", reader(paste0(
      "general_contract_provisions:",
      "'STRUCT(payer_name VARCHAR, plan_name VARCHAR, provisions VARCHAR)[]'"
    )), file_id))
  invisible(NULL)
}

# Retain root modifier definitions before inserting charge references, so the
# optional file-scoped foreign key can resolve to an existing parent row.
mrf_insert_modifier <- function(con, reader, file_id) {
  DBI::dbExecute(con, sprintf("
    CREATE TEMP TABLE mrf_modifier_input AS
    SELECT generate_subscripts(modifier_information, 1) AS modifier_id,
           unnest(modifier_information) AS m
    FROM %s", reader(paste0(
      "modifier_information:'STRUCT(code VARCHAR, description VARCHAR,",
      "setting VARCHAR, modifier_payer_information STRUCT(",
      "payer_name VARCHAR, plan_name VARCHAR, description VARCHAR)[])[]'"
    ))))
  DBI::dbExecute(con, sprintf("
    INSERT INTO modifier (file_id, modifier_id, modifier_code, description, setting)
    SELECT %d, modifier_id, m.code, m.description, m.setting
    FROM mrf_modifier_input", file_id))
  DBI::dbExecute(con, sprintf("
    INSERT INTO modifier_payer
      (file_id, modifier_id, modifier_payer_id,
       payer_name, plan_name, description)
    WITH payers AS (
      SELECT modifier_id,
             generate_subscripts(m.modifier_payer_information, 1) AS modifier_payer_id,
             unnest(m.modifier_payer_information) AS p
      FROM mrf_modifier_input
    )
    SELECT %d, modifier_id, modifier_payer_id,
           p.payer_name, p.plan_name, p.description
    FROM payers", file_id))
  DBI::dbExecute(con, "DROP TABLE mrf_modifier_input")
  invisible(NULL)
}

# Expand the charge's modifier array independently of payer terms. Group root
# definitions before joining so duplicate codes cannot multiply references.
mrf_insert_charge_modifier <- function(con, file_id) {
  DBI::dbExecute(con, sprintf("
    CREATE TEMP TABLE mrf_modifier_ref_input AS
    WITH refs AS (
      SELECT service_id, charge_id,
             generate_subscripts(modifier_code, 1) AS modifier_ref_id,
             unnest(modifier_code) AS code
      FROM mrf_charge_input
    ), definitions AS (
      SELECT modifier_code, COUNT(*) AS definition_count,
             MIN(modifier_id) AS definition_id
      FROM modifier
      WHERE file_id = %d AND modifier_code IS NOT NULL
      GROUP BY modifier_code
    )
    SELECT refs.*, definitions.definition_count,
           CASE WHEN definitions.definition_count = 1
                THEN definitions.definition_id END AS modifier_id
    FROM refs
    LEFT JOIN definitions ON refs.code = definitions.modifier_code", file_id))
  DBI::dbExecute(con, sprintf("
    INSERT INTO charge_modifier
      (file_id, service_id, charge_id, modifier_ref_id,
       modifier_code, modifier_id)
    SELECT %d, service_id, charge_id, modifier_ref_id, code, modifier_id
    FROM mrf_modifier_ref_input", file_id))

  # One finding per unresolved code and reason, with a representative source
  # position and occurrence count, avoids repeating the same message at scale.
  DBI::dbExecute(con, sprintf("
    INSERT INTO diagnostic (file_id, diagnostic_id, source_path, message)
    WITH unresolved AS (
      SELECT code,
             CASE WHEN definition_count IS NULL THEN 'missing'
                  ELSE 'ambiguous' END AS reason,
             MIN('standard_charge_information[' || service_id ||
               '].standard_charges[' || charge_id ||
               '].modifier_code[' || modifier_ref_id || ']') AS source_path,
             COUNT(*) AS reference_count,
             MAX(definition_count) AS definition_count
      FROM mrf_modifier_ref_input
      WHERE modifier_id IS NULL
      GROUP BY code, reason
    )
    SELECT %d,
           row_number() OVER (ORDER BY code NULLS FIRST) +
             COALESCE((SELECT MAX(diagnostic_id) FROM diagnostic WHERE file_id = %d), 0),
           source_path,
           CASE WHEN reason = 'missing' THEN
             'No root modifier definition matches code ' ||
               left(COALESCE(code, '<NULL>'), 80) || '; '
           ELSE
             definition_count || ' root modifier definitions match code ' ||
               left(COALESCE(code, '<NULL>'), 80) || '; '
           END || reference_count ||
             ' charge reference(s) retained without modifier_id.'
    FROM unresolved", file_id, file_id))
  DBI::dbExecute(con, "DROP TABLE mrf_modifier_ref_input")
  invisible(NULL)
}

# Pair the two root arrays by one-based position through the longer array.
# Stage this small source grain so a length mismatch can be observed without
# rereading the source or losing its unmatched position.
mrf_insert_file_context <- function(con, reader, file_id) {
  DBI::dbExecute(con, sprintf("
    CREATE TEMP TABLE mrf_location_input AS
    WITH root AS (
      SELECT location_name, hospital_address,
             COALESCE(array_length(location_name), 0) AS name_count,
             COALESCE(array_length(hospital_address), 0) AS address_count
      FROM %s
    ), positions AS (
      SELECT unnest(range(1, greatest(name_count, address_count) + 1)) AS location_id,
             location_name, hospital_address, name_count, address_count
      FROM root
    )
    SELECT location_id,
           list_extract(location_name, location_id) AS location_name,
           list_extract(hospital_address, location_id) AS hospital_address,
           name_count, address_count
    FROM positions", reader(
      "location_name:'VARCHAR[]',hospital_address:'VARCHAR[]'"
    )))
  DBI::dbExecute(con, sprintf("
    INSERT INTO file_location (file_id, location_id, location_name, hospital_address)
    SELECT %d, location_id, location_name, hospital_address
    FROM mrf_location_input", file_id))
  lengths <- DBI::dbGetQuery(con, "
    SELECT MAX(name_count) AS names, MAX(address_count) AS addresses
    FROM mrf_location_input")
  if (!is.na(lengths$names[[1L]]) &&
      lengths$names[[1L]] != lengths$addresses[[1L]]) {
    mrf_add_diagnostic(con, file_id, paste0(
      "Location arrays contain ", lengths$names[[1L]], " names and ",
      lengths$addresses[[1L]],
      " addresses; unmatched positions were retained with a NULL counterpart."
    ))
  }
  DBI::dbExecute(con, "DROP TABLE mrf_location_input")

  # NPI strings stay at root scope. No location or service links are inferred.
  DBI::dbExecute(con, sprintf("
    INSERT INTO file_npi (file_id, npi_id, type_2_npi)
    SELECT %d,
           generate_subscripts(type_2_npi, 1),
           unnest(type_2_npi)
    FROM %s", file_id, reader("type_2_npi:'VARCHAR[]'")))
  invisible(NULL)
}

# A present drug object gets a row even when its unit is absent or unusable.
# The narrow temporary relation shares projected values with the finding pass.
mrf_insert_drug <- function(con, reader, file_id) {
  DBI::dbExecute(con, sprintf("
    CREATE TEMP TABLE mrf_drug_input AS
    WITH services AS (
      SELECT generate_subscripts(standard_charge_information, 1) AS service_id,
             unnest(standard_charge_information) AS s
      FROM %s
    )
    SELECT service_id,
           s.drug_information.unit AS unit_raw,
           TRY_CAST(s.drug_information.unit AS DOUBLE) AS unit_value,
           s.drug_information.type AS drug_type
    FROM services
    WHERE s.drug_information IS NOT NULL", reader(
      "standard_charge_information:'STRUCT(drug_information STRUCT(unit VARCHAR, type VARCHAR))[]'"
    )))
  DBI::dbExecute(con, sprintf("
    INSERT INTO service_drug (file_id, service_id, drug_unit, drug_type)
    SELECT %d, service_id,
           CASE WHEN isfinite(unit_value) THEN unit_value END,
           drug_type
    FROM mrf_drug_input", file_id))
  DBI::dbExecute(con, sprintf("
    INSERT INTO diagnostic (file_id, diagnostic_id, source_path, message)
    SELECT %d,
           row_number() OVER (ORDER BY service_id) +
             COALESCE((SELECT MAX(diagnostic_id) FROM diagnostic WHERE file_id = %d), 0),
           'standard_charge_information[' || service_id || '].drug_information.unit',
           'Could not convert source value to a finite numeric value; stored as NULL. Value: ' ||
             left(unit_raw, 80)
    FROM mrf_drug_input
    WHERE unit_raw IS NOT NULL AND
          (unit_value IS NULL OR NOT isfinite(unit_value))", file_id, file_id))
  DBI::dbExecute(con, "DROP TABLE mrf_drug_input")
  invisible(NULL)
}
