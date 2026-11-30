# HPT JSON Relational Data Model

## Scope and source

This vignette is the **authoritative relational contract** for the
source-derived portion of the planned `cmsmrf` Hospital Price
Transparency (HPT) JSON v3 database. It describes information disclosed
in a source MRF and the relationships supported by its JSON structure.
The database and extraction functions have not been implemented.
Package-generated processing metadata, per-file outcomes, and
diagnostics will extend this same vignette in a later increment.

The source reference is the CMS [JSON schema
V3.0.0](https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/schemas/V3.0.0_Hospital_price_transparency_schema.json)
and [JSON data dictionary
v3.0](https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/README.md),
both at CMS repository commit
`6855f04377ec6e87f88798cd618a27a826eebd2a`.
[`mrf_specification()`](https://centralstatz.github.io/cmsmrf/reference/mrf_specification.md)
returns this reference. The schema defines JSON structure and some
conditions; the dictionary explains meanings and additional conditions.
Neither specifies the relational tables below. Table names, column
names, keys, and positional location/address pairing are **package
modeling decisions**.

Paths use `[]` for one JSON array element. In each column table,
*Source* is relative to the relation’s stated source path unless a full
path is shown. “Generated” identifies a package-assigned technical key,
not a CMS field. “CMS-required” and “conditional” describe source
expectations, not future physical `NOT NULL` constraints.
Dictionary-only fields are named explicitly because the pinned schema
does not enumerate them.

## Relation overview

The 12 source-derived relations retain the grains of the disclosed JSON:

| Parent | Direct source-derived children | Relationship |
|----|----|----|
| `mrf_file` | `file_location`, `file_npi`, `contract_provision`, `service`, `modifier` | File context and root arrays |
| `service` | `service_drug`, `service_code`, `charge` | Optional drug object, codes, charges |
| `charge` | `charge_modifier`, `payer_charge` | Modifier references and payer terms |
| `modifier` | `modifier_payer` | Payer-specific modifier explanations |

The root arrays `location_name[]` and `hospital_address[]` feed **one**
`file_location` relation by position. This follows the dictionary’s
description of corresponding locations and addresses; the JSON schema
itself does not enforce equal lengths or declare a link between the
arrays. No source key associates a service with a location or NPI, a
code with one particular charge within its service, a contract provision
with one payer term, or a modifier payer explanation with one payer
charge. Labels and repeated values are not substitute keys.

## Relational conventions

All relation and column names are lowercase `snake_case`. Every
source-derived relation has `file_id`, including for a single input
file. `file_id` is a compact positive `INTEGER` assigned by input order,
starting at 1. Other `*_id` keys are compact positive `INTEGER`
positions starting at 1 within the stated source array and parent key.
`location_id` is the shared position in the two paired root arrays. A
repeated value still receives its own positional key. These keys
identify *source occurrences* within one extraction, not stable
real-world hospitals, services, codes, payers, plans, or contracts.
Reordering inputs or array elements can change IDs.

Each relation below states its composite primary key (PK) and parent
foreign key (FK). Keys are separate columns rather than concatenated
strings. Logical types are `INTEGER` for technical keys, `TEXT` for JSON
strings, `BOOLEAN` for JSON booleans, and `DECIMAL` for JSON numbers.
`DECIMAL` denotes a decimal-capable logical value; its physical DuckDB
precision, scale, and overflow policy have not been chosen.
`last_updated_on` and `allowed_amount_count` remain `TEXT` to preserve
disclosed strings. The dictionary generally expects positive numeric
values, but this document does not implement validation.

An absent optional scalar is represented as `NULL`, never an invented
zero or empty string. A row exists when its source object or array
position exists; an absent optional array or object yields zero rows in
its relation. **All 12 relations retain their defined columns and key
relationships even when empty**, and the number of input files changes
rows, not the model. The pinned schema requires nonempty
`standard_charge_information[]`, `code_information[]`, and
`standard_charges[]`, and nonempty optional arrays when supplied. How to
preserve malformed values or distinguish explicit JSON `null` from
omission is deferred to processing design.

## File and hospital context

### `mrf_file`

**Grain:** One available JSON root per source MRF. **Source path:** root
object. **PK:** `file_id`. Processing records for every *attempted* file
are outside this source-derived portion.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Input-file position |
| `hospital_name` | TEXT | `hospital_name` | CMS-required | Disclosed legal hospital name |
| `last_updated_on` | TEXT | `last_updated_on` | CMS-required | Source update date string; CMS expects `YYYY-MM-DD` |
| `declared_version` | TEXT | `version` | CMS-required | Source-declared template version; not proof of conformance |
| `license_state` | TEXT | `license_information.state` | CMS-required | Reported licensure state |
| `license_number` | TEXT | `license_information.license_number` | Optional | Reported license number |
| `attestation_text` | TEXT | `attestation.attestation` | CMS-required | Published statement; schema expects its specified text |
| `confirm_attestation` | BOOLEAN | `attestation.confirm_attestation` | CMS-required | Disclosed Boolean, including `FALSE` if reported |
| `attester_name` | TEXT | `attestation.attester_name` | CMS-required | Named attester |
| `financial_aid_policy` | TEXT | `financial_aid_policy` | Optional; dictionary-only | Policy description or URL |

Licensure and attestation are one-to-one root objects and are
represented as columns here. Their CMS-required fields are source
expectations; later work will decide how to report absent or irregular
objects. `financial_aid_policy` is defined by the dictionary but is not
a named property in the pinned schema.

### `file_location`

**Grain:** One reported position across root `location_name[]` and
`hospital_address[]`. **Source paths:** both root arrays. **PK:**
(`file_id`, `location_id`). **FK:** `file_id` → `mrf_file`.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Parent file |
| `location_id` | INTEGER | Generated from array position | Key | One-based shared position |
| `location_name` | TEXT | `location_name[location_id]` | Nullable when unmatched | Disclosed location name at this position |
| `hospital_address` | TEXT | `hospital_address[location_id]` | Nullable when unmatched | Disclosed physical address at this position |

Both source arrays are CMS-required and nonempty under the schema. The
**approved positional interpretation** pairs their first values, second
values, and so on. The relation has a row for every position through the
longer array; an absent counterpart is `NULL`, so unequal lengths do not
discard information. For example, three names and two addresses produce
a third row with a name and missing address. This representation does
not assert that unequal arrays conform to CMS requirements. Diagnostic
and processing behavior for that case comes later. No link to a
particular NPI, service, charge, or payer term is inferred.

### `file_npi`

**Grain:** One reported type 2 organizational NPI occurrence. **Source
path:** `type_2_npi[]`. **PK:** (`file_id`, `npi_id`). **FK:** `file_id`
→ `mrf_file`.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Parent file |
| `npi_id` | INTEGER | Generated from array position | Key | NPI occurrence position |
| `type_2_npi` | TEXT | Array element | CMS-required array member | Disclosed NPI; text preserves leading zeros |

The schema requires a nonempty NPI array, but supplies no
NPI-to-location or NPI-to-service key.

### `contract_provision`

**Grain:** One root general contract provision object. **Source path:**
`general_contract_provisions[]` (dictionary-only optional array).
**PK:** (`file_id`, `provision_id`). **FK:** `file_id` → `mrf_file`.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Parent file |
| `provision_id` | INTEGER | Generated from array position | Key | Provision occurrence position |
| `payer_name` | TEXT | `payer_name` | Optional | Payer label, if supplied |
| `plan_name` | TEXT | `plan_name` | Optional | Plan label, if supplied |
| `provisions` | TEXT | `provisions` | Dictionary-required within object | Disclosed aggregate or claim-level provision |

The dictionary permits provisions for specific payer/plan labels or
across plans. A matching label does not create a source FK to
`payer_charge` or prove that a provision applies to each charge for that
payer. The pinned schema does not enumerate this optional root array or
its fields.

## Services, codes, and drugs

### `service`

**Grain:** One service disclosure object. **Source path:**
`standard_charge_information[]`. **PK:** (`file_id`, `service_id`).
**FK:** `file_id` → `mrf_file`.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Parent file |
| `service_id` | INTEGER | Generated from array position | Key | Service occurrence position |
| `description` | TEXT | `description` | CMS-required | Disclosed item or service description |

Repeated descriptions and billing codes do not make separate source
disclosures interchangeable services.

### `service_drug`

**Grain:** Zero or one drug-information object per service. **Source
path:** `standard_charge_information[].drug_information`. **PK and FK:**
(`file_id`, `service_id`) → `service`.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Parent file |
| `service_id` | INTEGER | Generated | Key | Parent service |
| `drug_unit` | DECIMAL | `unit` | CMS-required within object | Reported drug unit value |
| `drug_type` | TEXT | `type` | CMS-required within object | Schema-listed unit type |

**Keep this relation separate.** Its row distinguishes a supplied but
irregular drug object from an absent object; flattening these fields
into `service` would lose that distinction. The schema conditionally
requires drug information when a service has an NDC code. Whether
irregular values can be retained is a later processing decision.

### `service_code`

**Grain:** One billing or accounting code occurrence within a service.
**Source path:** `standard_charge_information[].code_information[]`.
**PK:** (`file_id`, `service_id`, `code_id`). **FK:** (`file_id`,
`service_id`) → `service`.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Parent file |
| `service_id` | INTEGER | Generated | Key | Parent service |
| `code_id` | INTEGER | Generated from array position | Key | Code occurrence position |
| `code` | TEXT | `code` | CMS-required | Disclosed billing or accounting code |
| `code_type` | TEXT | `type` | CMS-required | Schema-listed coding system |

Codes belong to their service. The source does not identify which
particular charge or payer term a code within that service selects;
joining every code to every charge would invent separate disclosed
prices.

## Charge contexts and payer terms

### `charge`

**Grain:** One standard-charge context within a service. **Source
path:** `standard_charge_information[].standard_charges[]`. **PK:**
(`file_id`, `service_id`, `charge_id`). **FK:** (`file_id`,
`service_id`) → `service`.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Parent file |
| `service_id` | INTEGER | Generated | Key | Parent service |
| `charge_id` | INTEGER | Generated from array position | Key | Charge occurrence position |
| `setting` | TEXT | `setting` | CMS-required | `inpatient`, `outpatient`, or `both` |
| `gross_charge` | DECIMAL | `gross_charge` | Optional | Undiscounted chargemaster amount |
| `discounted_cash` | DECIMAL | `discounted_cash` | Optional | Cash-paying individual’s charge |
| `minimum` | DECIMAL | `minimum` | Conditional | De-identified minimum negotiated **dollar** charge |
| `maximum` | DECIMAL | `maximum` | Conditional | De-identified maximum negotiated **dollar** charge |
| `additional_generic_notes` | TEXT | `additional_generic_notes` | Optional | Source note at charge scope |
| `billing_class` | TEXT | `billing_class` | Optional; dictionary-only | Billing class at charge scope |

At least one gross, cash, or payer-specific negotiated charge form is
expected for a charge context. If a nested payer term has a negotiated
dollar amount, the schema requires both bounds. They summarize dollar
charges and do not identify the payer at an extreme. `billing_class` is
a dictionary-defined charge field with recommended values
`professional`, `facility`, and `both`; the pinned schema does not
enumerate it. Gross, cash, and bounds remain at charge scope rather than
being copied into each payer term.

### `charge_modifier`

**Grain:** One modifier-code reference occurrence within a charge.
**Source path:**
`standard_charge_information[].standard_charges[].modifier_code[]`.
**PK:** (`file_id`, `service_id`, `charge_id`, `modifier_ref_id`).
**FK:** (`file_id`, `service_id`, `charge_id`) → `charge`.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Parent file |
| `service_id` | INTEGER | Generated | Key | Parent service |
| `charge_id` | INTEGER | Generated | Key | Parent charge |
| `modifier_ref_id` | INTEGER | Generated from array position | Key | Reference occurrence position |
| `modifier_code` | TEXT | Array element | CMS-required array member | Disclosed modifier code |
| `modifier_id` | INTEGER | Resolved from unique code match | Nullable FK | Root modifier position, if unambiguous |

`modifier_id` may reference (`file_id`, `modifier_id`) in `modifier`
**only** when exactly one root modifier object in the file reports that
code. It stays `NULL` if no definition matches or several match. A
resolved definition does not calculate an adjustment or prove that its
optional setting applies. The source schema does not enforce uniqueness
of root modifier codes.

### `payer_charge`

**Grain:** One payer/plan negotiated term within a charge. **Source
path:**
`standard_charge_information[].standard_charges[].payers_information[]`.
**PK:** (`file_id`, `service_id`, `charge_id`, `payer_id`). **FK:**
(`file_id`, `service_id`, `charge_id`) → `charge`.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Parent file |
| `service_id` | INTEGER | Generated | Key | Parent service |
| `charge_id` | INTEGER | Generated | Key | Parent charge |
| `payer_id` | INTEGER | Generated from array position | Key | Payer-term occurrence position |
| `payer_name` | TEXT | `payer_name` | CMS-required | Disclosed payer label |
| `plan_name` | TEXT | `plan_name` | CMS-required | Disclosed plan label |
| `methodology` | TEXT | `methodology` | CMS-required | Contract method named by CMS |
| `standard_charge_dollar` | DECIMAL | `standard_charge_dollar` | Conditional | Negotiated dollar amount |
| `standard_charge_percentage` | DECIMAL | `standard_charge_percentage` | Conditional | Negotiated percentage, e.g. `70.5` for 70.5% |
| `standard_charge_algorithm` | TEXT | `standard_charge_algorithm` | Conditional | Disclosed algorithm or formula |
| `median_amount` | DECIMAL | `median_amount` | Conditional | Historical median total allowed amount |
| `percentile_10_amount` | DECIMAL | `10th_percentile` | Conditional | Historical 10th-percentile total allowed amount |
| `percentile_90_amount` | DECIMAL | `90th_percentile` | Conditional | Historical 90th-percentile total allowed amount |
| `allowed_amount_count` | TEXT | `count` | Conditional | Remittance count or category, preserved as text |
| `additional_payer_notes` | TEXT | `additional_payer_notes` | Conditional | Disclosed payer note |

At least one of the three negotiated charge forms must be reported for a
payer term; multiple forms may coexist. The model does not prefer one,
convert a percentage or algorithm to dollars, or interpret an absent
amount as zero. The five CMS methodology values are `case rate`,
`fee schedule`, `percent of total billed charges`, `per diem`, and
`other`; `other` calls for an explanatory payer note.

The median and percentiles summarize *historical total allowed amounts*,
not negotiated prices or future estimates. A percentage or algorithm
calls for `count` and, unless that count is `"0"`, all three statistics.
The count source is a string: `"0"`, `"1 through 10"`, or digits for 11
or more. It cannot always be treated as a numeric count. When count is
`"0"`, the schema specifically requires `additional_payer_notes`, while
the dictionary permits explanation in either payer-specific or generic
notes. Both note fields are retained; the discrepancy is not silently
resolved. A negotiated dollar term calls for the charge-level
de-identified bounds.

## Modifier descriptions

### `modifier`

**Grain:** One root modifier definition. **Source path:**
`modifier_information[]` (optional root array). **PK:** (`file_id`,
`modifier_id`). **FK:** `file_id` → `mrf_file`.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Parent file |
| `modifier_id` | INTEGER | Generated from array position | Key | Modifier occurrence position |
| `modifier_code` | TEXT | `code` | CMS-required | Disclosed modifier code |
| `description` | TEXT | `description` | CMS-required | Common modifier name |
| `setting` | TEXT | `setting` | Optional | Setting where modifier applies |

The relational name `modifier_code` aligns with
`charge_modifier.modifier_code`; the source field remains
`modifier_information[].code`. Neither the schema nor a repeated code
value establishes a unique modifier definition.

### `modifier_payer`

**Grain:** One payer/plan explanation within a modifier definition.
**Source path:** `modifier_information[].modifier_payer_information[]`.
**PK:** (`file_id`, `modifier_id`, `modifier_payer_id`). **FK:**
(`file_id`, `modifier_id`) → `modifier`.

| Column | Type | Source | Requiredness | Meaning |
|----|----|----|----|----|
| `file_id` | INTEGER | Generated | Key | Parent file |
| `modifier_id` | INTEGER | Generated | Key | Parent modifier |
| `modifier_payer_id` | INTEGER | Generated from array position | Key | Explanation occurrence position |
| `payer_name` | TEXT | `payer_name` | CMS-required | Disclosed payer label |
| `plan_name` | TEXT | `plan_name` | CMS-required | Disclosed plan label |
| `description` | TEXT | `description` | CMS-required | Explanation of how modifier may change a charge |

Matching labels do not create a key to `payer_charge` or assert an
amount for a specific service. The pinned schema requires a nonempty
`modifier_payer_information[]` array within each root modifier object.

## Interpretation and limits

This model preserves source scopes rather than manufacturing identities
or comparable prices. A charge’s `minimum` and `maximum` are
de-identified negotiated-dollar bounds, not payer rates. `gross_charge`
and `discounted_cash` have different meanings from negotiated dollar,
percentage, and algorithm terms. The allowed-amount statistics summarize
historical remittances; `allowed_amount_count` may be categorical.
Setting, billing class, code type, drug unit/type, methodology,
modifiers, and notes qualify interpretation. A code, description, payer
name, or plan name is never a cross-file identity key.

The dictionary permits hospital-created attributes beyond its named
fields. This contract includes its named optional
`financial_aid_policy`, `general_contract_provisions`, and
`billing_class`, but does not claim to interpret all extensions. The
schema leaves these three attributes unenumerated. Source versions
outside the supported reference, malformed or partly usable files,
unequal location/address arrays, ambiguous modifier codes, and absent or
unexpected fields require later processing and diagnostic decisions.
Those decisions must preserve useful disclosed information without
silently repairing or reinterpreting it.

The physical DuckDB column types and constraints, processing metadata
and diagnostics, example files, inspection, and extraction remain to be
established. This vignette states the source-derived logical contract
only. Once the complete model is defined, one maintained relational
diagram is intended for reuse here and in the README; no final diagram
is asserted by this source-only draft.
