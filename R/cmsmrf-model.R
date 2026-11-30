#' Source-derived HPT JSON v3 relational model
#'
#' @description
#' This is the source-derived portion of the proposed `cmsmrf` relational
#' contract for the initial Hospital Price Transparency (HPT) JSON v3 release.
#' It describes published fields and their explicit JSON nesting; no parser or
#' database is implemented yet. Package-generated processing metadata,
#' attempted-file outcomes, and diagnostics will be specified separately.
#'
#' @details
#' The authority is the CMS JSON schema V3.0.0 and JSON data dictionary v3.0
#' at repository commit `6855f04377ec6e87f88798cd618a27a826eebd2a`;
#' [mrf_specification()] returns their pinned URLs. Paths below are relative
#' to the JSON root. `[]` denotes one array element. The three dictionary-only
#' optional attributes are identified explicitly; the pinned schema does not
#' enumerate them. This model is a package-defined decomposition, not a CMS
#' database specification or a claim that a published file conforms to CMS
#' rules.
#'
#' The relation hierarchy is `mrf_file` -> (`file_location`, `file_address`,
#' `file_npi`, `contract_provision`, `service`, `modifier`); `service` ->
#' (`service_drug`, `service_code`, `charge`); `charge` ->
#' (`charge_modifier`, `payer_charge`); and `modifier` -> `modifier_payer`.
#' There is no service-to-location, code-to-charge, payer-to-contract, or
#' modifier-payer-to-payer-charge FK in the source.
#'
#' Each relation below has the same named columns and logical types whether a
#' database represents one or many input files. All relations, including those
#' for optional source arrays or objects, have typed definitions even when
#' empty. `file_id` is a separate compact positive integer assigned by input
#' order, starting at 1, and is retained even for single-file input. Other
#' `*_id` columns are compact positive integers equal to one-based positions
#' in the source array named for their relation, scoped by their parent key.
#' They distinguish source occurrences, not real-world entities or stable IDs
#' across reorganized files. They may be assigned independently within each
#' parent; no concatenated identifiers or code-value keys are used.
#'
#' Logical types are `INTEGER` for technical IDs and positions, `TEXT` for JSON
#' strings, `BOOLEAN` for JSON booleans, and `DECIMAL` for JSON numbers. `DECIMAL`
#' means a decimal-capable logical value, not a fixed physical precision or a
#' floating-point conversion; exact DuckDB precision and overflow behavior
#' remain for extraction feasibility work. `last_updated_on` and `count` remain
#' `TEXT` to preserve their source strings; the former is expected to be an
#' ISO date, while the latter can be `"0"`, `"1 through 10"`, or digits for
#' 11 or more. All source values retain their disclosed value and scope.
#' The dictionary generally expects positive numeric values; this logical
#' contract does not replace its conditional requirements or validate them.
#'
#' A primary key (PK) consists of the columns listed for its relation. A
#' foreign key (FK) consists of the same parent-key columns, as stated below.
#' All key columns are required. For a conforming source, CMS-required fields
#' are expected to have values; an absent optional scalar is `NULL`, never
#' zero or an empty string invented by the package. Whether malformed or
#' nonconforming values can be retained in a partial extraction is deferred.
#' Source array positions preserve repetition and ordering; required arrays
#' have at least one element under the pinned schema, while optional arrays
#' may be absent. A row's presence records that its source object or array
#' element existed, including when its optional scalar fields are absent.
#'
#' @section File and hospital context:
#' `mrf_file` has one row per available JSON root. PK: `file_id` (`INTEGER`).
#' Its source fields are:
#'
#' * `hospital_name` (`TEXT`, required): `hospital_name`, the disclosed legal
#'   hospital name.
#' * `last_updated_on` (`TEXT`, required): `last_updated_on`, the file's reported
#'   update date, expected in `YYYY-MM-DD` form.
#' * `declared_version` (`TEXT`, required): `version`, the source's own template
#'   version string; it is not proof of schema conformance.
#' * `license_state` (`TEXT`, required): `license_information.state`.
#' * `license_number` (`TEXT`, optional):
#'   `license_information.license_number`.
#' * `attestation_text` (`TEXT`, required): `attestation.attestation`, the
#'   published statement, retained as text; the schema expects its specified
#'   statement verbatim.
#' * `confirm_attestation` (`BOOLEAN`, required):
#'   `attestation.confirm_attestation`; a disclosed `FALSE` is not changed to
#'   `TRUE`.
#' * `attester_name` (`TEXT`, required): `attestation.attester_name`.
#' * `financial_aid_policy` (`TEXT`, optional, dictionary-only): the optional
#'   root `financial_aid_policy` description or URL.
#'
#' `file_location` has one row per `location_name[]` string. PK:
#' (`file_id`, `location_id`); FK: `file_id` to `mrf_file`. `location_id` is
#' the array position. `location_name` (`TEXT`, required) maps to the string
#' itself. `file_address` similarly has PK (`file_id`, `address_id`), FK
#' `file_id`, and `hospital_address` (`TEXT`, required) from
#' `hospital_address[]`; `address_id` is its array position. The dictionary
#' describes addresses as corresponding to locations, but the schema supplies
#' two independent arrays and no per-address location ID. Position permits
#' comparison without asserting a complete or unique relationship.
#'
#' `file_npi` has one row per `type_2_npi[]` string. PK: (`file_id`, `npi_id`);
#' FK: `file_id` to `mrf_file`. `npi_id` is array position and `type_2_npi`
#' (`TEXT`, required) preserves the disclosed identifier, including leading
#' zeros. No NPI-to-location or NPI-to-service link is supplied by the JSON.
#'
#' `contract_provision` has one row per
#' `general_contract_provisions[]` object (dictionary-only root option).
#' PK: (`file_id`, `provision_id`); FK: `file_id` to `mrf_file`;
#' `provision_id` is array position. `payer_name` and `plan_name` (`TEXT`,
#' optional) and `provisions` (`TEXT`, required) map to the like-named object
#' fields. Their payer/plan labels provide context, not an explicit FK to an
#' individual payer term or service. A provision may apply across plans or at
#' claim level, so the model does not attach it to every matching charge.
#'
#' @section Services, codes, and drugs:
#' `service` has one row per `standard_charge_information[]` object. PK:
#' (`file_id`, `service_id`); FK: `file_id` to `mrf_file`; `service_id` is its
#' source position. `description` (`TEXT`, required) maps to
#' `standard_charge_information[].description`. Two equal descriptions or
#' billing codes do not make two source entries the same service.
#'
#' `service_drug` has at most one row per service, present only when its
#' `drug_information` object exists. PK and FK: (`file_id`, `service_id`) to
#' `service`. `drug_unit` (`DECIMAL`, required within the object) maps to
#' `drug_information.unit`; `drug_type` (`TEXT`, required within the object)
#' maps to `drug_information.type`, the schema's measurement-type enum. A
#' service with an NDC code is expected to
#' have this object under the schema. A separate row preserves the distinction
#' between an absent object and one with missing fields in an irregular file.
#'
#' `service_code` has one row per `code_information[]` object beneath a
#' service. PK: (`file_id`, `service_id`, `code_id`); FK:
#' (`file_id`, `service_id`) to `service`; `code_id` is its array position.
#' `code` and `code_type` (`TEXT`, required) map to `.code` and `.type` in that
#' object: a billing/accounting code and its schema-listed coding type. A code
#' is source data, never a PK or cross-file service identity.
#' Codes belong to their parent service; the schema does not identify which
#' particular charge or payer term a given code within that service selects.
#'
#' @section Charge contexts and payer terms:
#' `charge` has one row per `standard_charges[]` object beneath a service.
#' PK: (`file_id`, `service_id`, `charge_id`); FK: (`file_id`, `service_id`)
#' to `service`; `charge_id` is its source position. Fields map to that object:
#'
#' * `setting` (`TEXT`, required): `.setting` (`inpatient`, `outpatient`, or
#'   `both`).
#' * `gross_charge` and `discounted_cash` (`DECIMAL`, optional): the like-named
#'   values, distinct from negotiated charges.
#' * `minimum` and `maximum` (`DECIMAL`, optional): the like-named
#'   de-identified bounds over negotiated **dollar** charges, not payer rates.
#' * `additional_generic_notes` (`TEXT`, optional): the like-named source note.
#' * `billing_class` (`TEXT`, optional, dictionary-only): `.billing_class`;
#'   the dictionary recommends `professional`, `facility`, or `both`.
#'
#' `charge_modifier` has one row per `modifier_code[]` string under a charge.
#' PK: (`file_id`, `service_id`, `charge_id`, `modifier_ref_id`); FK: charge
#' key to `charge`; `modifier_ref_id` is array position. `modifier_code`
#' (`TEXT`, required) is the source string. `modifier_id` (`INTEGER`, optional)
#' may refer to (`file_id`, `modifier_id`) in `modifier` only when exactly one
#' modifier object in that file has the same code. It remains `NULL` if the
#' code is missing from the root definitions or matches multiple definitions.
#' A resolved reference identifies a reported definition, not a calculated
#' adjustment or a guarantee that the definition's optional setting applies.
#'
#' `payer_charge` has one row per `payers_information[]` object beneath a
#' charge. PK: (`file_id`, `service_id`, `charge_id`, `payer_id`); FK: charge
#' key to `charge`; `payer_id` is source position. Fields map to that object:
#'
#' * `payer_name`, `plan_name`, and `methodology` (`TEXT`, required): the
#'   like-named strings; methodology is one of `case rate`, `fee schedule`,
#'   `percent of total billed charges`, `per diem`, or `other` in the schema.
#' * `standard_charge_dollar` (`DECIMAL`, optional): a negotiated dollar amount.
#' * `standard_charge_percentage` (`DECIMAL`, optional): a negotiated percentage
#'   reported as a number such as `70.5`, not `0.705` for 70.5 percent.
#' * `standard_charge_algorithm` (`TEXT`, optional): the negotiated algorithm
#'   or formula as disclosed, without evaluating it.
#' * `median_amount`, `percentile_10_amount`, and `percentile_90_amount`
#'   (`DECIMAL`, optional): source `.median_amount`, `.10th_percentile`, and
#'   `.90th_percentile`, respectively. These summarize *historical allowed
#'   amounts*, not negotiated rates or price estimates.
#' * `count` (`TEXT`, optional): source `.count`, retaining its category or
#'   numeric string rather than coercing `"1 through 10"` to a number.
#' * `additional_payer_notes` (`TEXT`, optional): the like-named source note.
#'
#' The dictionary and schema require at least one of the three negotiated
#' forms when a payer object is present. Several may coexist; no preference,
#' dollar conversion, or normalization is implied. A payer percentage or
#' algorithm calls for `count` and, unless it is `"0"`, three allowed-amount
#' statistics. `"0"` calls for explanatory notes. A dollar charge calls for
#' charge-level de-identified bounds. `methodology = "other"` calls for a
#' payer note. These are source expectations, not executable validation rules
#' or defaults inserted into missing fields. A payer label, methodology, or
#' contract provision alone is not a unique payer or contract identity.
#' For `count = "0"`, the schema specifically requires
#' `additional_payer_notes`, whereas the dictionary permits an explanation
#' in payer-specific or generic notes. Both notes are retained; the
#' discrepancy is not resolved by this model.
#'
#' @section Modifier descriptions:
#' `modifier` has one row per optional root `modifier_information[]` object.
#' PK: (`file_id`, `modifier_id`); FK: `file_id` to `mrf_file`;
#' `modifier_id` is source position. `code` and `description` (`TEXT`,
#' required) and `setting` (`TEXT`, optional) map to the like-named object
#' fields. The schema does not declare `code` unique.
#'
#' `modifier_payer` has one row per `modifier_payer_information[]` object
#' beneath a modifier. PK: (`file_id`, `modifier_id`, `modifier_payer_id`);
#' FK: (`file_id`, `modifier_id`) to `modifier`; `modifier_payer_id` is source
#' position. `payer_name`, `plan_name`, and `description` (`TEXT`, required)
#' map to the like-named fields. These explain how a modifier may affect a
#' payer's standard charge. Matching labels do not create a key to
#' `payer_charge` or assert an amount for a specific service.
#'
#' @section Boundaries and interpretation:
#' The source relations retain service, code, charge, payer, modifier, and
#' root-context grains separately. In particular, codes and charges are
#' siblings under a service; cross-joining them into supposedly distinct
#' disclosed prices would invent relationships. Charge-level gross/cash
#' amounts and bounds are not copied into each payer term as separate source
#' values. Optional fields stay nullable and optional relations stay defined
#' but empty when absent. The same model applies to one or many files.
#'
#' CMS permits hospital-created attributes beyond its named fields. Their
#' representation and diagnostics, irregular or unsupported source handling,
#' physical DuckDB types and constraints, attempted-file inventory, and
#' processing outcomes are outside this source-derived increment. In
#' particular, the dictionary's root optional fields and charge-level
#' `billing_class` are named here even though the schema does not enumerate
#' them; this does not imply all other extension fields are understood.
#'
#' @references
#' [CMS HPT JSON schema V3.0.0](https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/schemas/V3.0.0_Hospital_price_transparency_schema.json)
#' and [CMS HPT JSON data dictionary v3.0](https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/README.md).
#'
#' @seealso [mrf_specification()]
#' @name cmsmrf-model
NULL
