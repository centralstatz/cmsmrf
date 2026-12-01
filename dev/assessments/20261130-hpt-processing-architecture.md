# HPT JSON processing architecture for the source-faithful DuckDB model

- Assessment date: 2026-11-30
- Package development version: `0.0.0.9000`
- Target release: `0.0.1`
- Scope: proposed internal processing flow for Increment 2.1; practical feasibility and implementation remain for later increments

## Basis and evidence boundary

This assessment translates the approved [architecture](../architecture.md), [Stage 2 plan](../development-plan.md), and authoritative [16-relation data model](../../vignettes/data-model.Rmd) into a testable processing direction. The source contract comes from the pinned CMS HPT JSON schema V3.0.0 and data dictionary v3.0 at commit `6855f04377ec6e87f88798cd618a27a826eebd2a`, as documented in `mrf_specification()` and the Stage 1 model; individual hospital files do not redefine it. Official DuckDB 2.0 and DBI documentation was reviewed on 2026-11-30. The two bundled fictional JSON examples and Stage 1 handoff were inspected. No large-file performance or full extraction result is claimed.

The statements labeled **Documented** below describe supported mechanisms. **Proposed** statements are package design recommendations, subject to Increment 2.2. **Observed** statements identify only work actually run here. **Unverified** statements identify questions requiring a practical test.

## Relevant technical capabilities and limits

- **Documented:** DuckDB can read JSON as a single `JSON` value with [`read_json_objects(..., format = 'unstructured')`](https://duckdb.org/docs/2.0/data/json/loading_json), or read selected, typed columns with [`read_json`](https://duckdb.org/docs/2.0/data/json/loading_json). The former offers a simple root representation for a single-root HPT document. The JSON reader documents `maximum_object_size`, defaulting to 16,777,216 bytes per object. This is a consequential configuration and resource question for very large HPT roots, not evidence of successful large-file processing.
- **Documented:** [`json_each`](https://duckdb.org/docs/2.0/data/json/json_functions) expands a JSON array into rows while exposing its zero-based `key` and element `value`; a lateral invocation can use a parent JSON value. `CAST(key AS INTEGER) + 1` maps valid array keys to the model's one-based positions. JSON extraction functions access scalar and nested values. [`json_transform`](https://duckdb.org/docs/2.0/data/json/json_functions) can cast selected JSON structure to DuckDB `LIST`/`STRUCT`, but omitted properties do not survive that projection. Typed [`unnest` with `generate_subscripts`](https://duckdb.org/docs/2.0/sql/query_syntax/unnest) is another possible positional route; parallel unnest pads unequal lists with `NULL`, which needs deliberate use rather than an implicit sibling pairing.
- **Documented:** A file-backed [DuckDB connection](https://duckdb.org/docs/2.0/connect/overview) persists relations. [`CREATE TEMP TABLE`](https://duckdb.org/docs/2.0/sql/statements/create_table) is connection-local; DuckDB can spill temporary data to its configured temporary directory. [DuckDB's R client](https://duckdb.org/docs/2.0/clients/r) uses DBI connections and SQL execution. `dbExecute()` can run database-side writes and `dbGetQuery()` can return small counts or status results. [`dbWithTransaction()`](https://dbi.r-dbi.org/articles/spec) provides DBI transaction semantics, although package failure policy is not selected here.
- **Documented:** DuckDB provides [`INTEGER`, `BIGINT`, `DECIMAL`, `VARCHAR`, `BOOLEAN`, and `DATE`](https://duckdb.org/docs/2.0/sql/data_types/overview), plus [timestamp types](https://duckdb.org/docs/2.0/sql/data_types/timestamp). The [R client](https://r.duckdb.org/reference/duckdb.html) defaults to R numeric conversion for returned `BIGINT`; `bigint = "integer64"` is available when exact large integer retrieval is needed. This is an R result-conversion issue, not a reason to narrow persisted counts.

**Observed environmental limit:** DuckDB 2.0.0 and DBI 1.3.0 are installed locally. A bounded R/DBI probe attempted `read_json_objects()` plus lateral `json_each()` against `hospital-detailed.json`; a short repeat confirmed the same failure. DuckDB stopped before reading data because it tried to auto-install the JSON extension under `/Users/alexzajichek/.duckdb/extensions/v2.0.0`, which this sandbox cannot create. No JSON extension file was found in the existing local extension directory. Thus the example query and its expected row positions were **not** empirically confirmed here. This is an extension availability/permission limit; it does not demonstrate a defect in the proposed SQL or establish large-file feasibility. No further network or permission workaround was attempted.

## Proposed internal flow

```text
R: ordered input paths, provenance, connection, progress, outcome
  -> DuckDB: one file-backed output connection
  -> DuckDB JSON reader: one root JSON value per input (first candidate)
  -> DuckDB SQL: root and nested rows at natural source grains
  -> DuckDB: connection-local stages only where they prevent repeated traversal
  -> DuckDB SQL: insert into persistent, typed 16-relation output
  -> R: small status/count results and connection cleanup
```

**Proposed:** R assigns `file_id` from caller-supplied input order, passes paths safely to database execution, records file provenance and processing outcomes, opens and closes a single file-backed DuckDB connection, and coordinates progress. It does not deserialize whole service arrays or accumulate large data frames. Whether a file's bytes are hashed, how failed files are isolated, and when a transaction commits are later processing decisions. Avoid embedding untrusted paths directly in SQL literals; use a safe binding or quoting route confirmed with the R client.

The first ingestion candidate is the native unstructured JSON reader with one root `JSON` value per input. Ingestion is distinct from extraction: the root JSON is then traversed inside DuckDB by SQL. Keep it connection-local for one-file work unless a measured reason favors another staging form. A `_service` temporary relation would hold `(file_id, service_id, service_json)` and a `_charge` relation `(file_id, service_id, charge_id, charge_json)` only if repeated scans would otherwise be material; these are internal implementation stages, not extra output tables or a second database. If a root object is too large for native ingestion or practical memory, Increment 2.2 should investigate a narrow way to feed rows into the same SQL and persistence path before considering external intermediates.

For a successfully read root, create the documented persistent relations with their defined columns even when empty; use typed SQL projections or inserts for each source grain. The following is **illustrative, unexecuted** SQL for positional expansion, assuming an internal `root(file_id, doc)` relation with the ingested JSON value; it is not a complete extractor:

```sql
SELECT root.file_id AS file_id,
       CAST(s.key AS INTEGER) + 1 AS service_id,
       CAST(c.key AS INTEGER) + 1 AS charge_id,
       c.value AS charge_json
FROM root,
     LATERAL json_each(root.doc, '$.standard_charge_information') AS s,
     LATERAL json_each(s.value, '$.standard_charges') AS c;
```

Persist `service` from `standard_charge_information[]`; derive `service_code` independently from each service's `code_information[]`; derive `charge` independently from each service's `standard_charges[]`; derive `payer_charge` and `charge_modifier` independently from each charge's `payers_information[]` and `modifier_code[]`. Every child carries its parent's positional key and its own one-based position. Do not join sibling code and charge arrays together, or sibling payer and modifier arrays, because that creates source-unsupported combinations. Materialize `service_drug` only when `drug_information` exists as a source object, keeping a supplied irregular object distinct from absence. Root `modifier_information[]` expands to `modifier`, then its nested payer explanations to `modifier_payer`. Resolve `charge_modifier.modifier_id` only when exactly one root modifier in the same file has that code; otherwise leave it `NULL` and retain the reference occurrence.

At root level, project `mrf_file` scalar, licensure, and attestation values; expand `type_2_npi[]` to `file_npi` and optional dictionary-defined `general_contract_provisions[]` to `contract_provision`. For `file_location`, expand `location_name[]` and `hospital_address[]` separately, then use the union of their positional keys and a positional full join so unmatched values survive as `NULL`. Match by position only, never value. An absent optional array yields a typed empty output relation. Preserve dictionary-defined `financial_aid_policy`, `general_contract_provisions`, and charge-level `billing_class` even though the pinned schema does not enumerate them. Do not project away known fields merely because a schema-driven typed reader omits them. Later diagnostic policy must handle unexpected properties or malformed values without silent loss of relevant information.

Retain gross and cash amounts and de-identified dollar bounds on `charge`; retain negotiated dollar, percentage, algorithm, historical allowed-amount statistics, and source `count` on `payer_charge` in separate columns. A percentage or algorithm is not converted to a dollar amount. `last_updated_on` and `allowed_amount_count` remain source text. Root provisions, NPI, locations, service codes, and modifier-payer explanations do not acquire links to individual charges or payer terms through repeated labels.

## Physical types and dependencies

**Proposed:** map logical positional keys to DuckDB `INTEGER` when their range is sufficient, file-byte sizes and materialized counts to `BIGINT`, logical text to `VARCHAR`, booleans to `BOOLEAN`, reference dates to `DATE`, and source decimal values to a chosen `DECIMAL(p,s)`. The package-generated `created_at` is a UTC instant; `TIMESTAMPTZ` may best preserve that meaning, but the exact physical representation and R round-trip need confirmation. Choose precision, scale, overflow and invalid-cast behavior with actual source examples in later work. Keep source strings that the model calls text as text. SQL casts must not silently convert an unprocessable reported value to an apparently valid zero or a completed row.

DBI and DuckDB are the anticipated core runtime dependencies because the proposed path uses DBI coordination and native DuckDB JSON, SQL, and persistent storage. They are **not added to `DESCRIPTION` in this assessment**. No separate JSON parser, Parquet dependency, schema framework, or format-independent ingestion layer is justified yet. SHA-256 support is a later demonstrated-need choice, as is any transaction or diagnostic helper.

## Model review using bundled examples

This is a **static trace**, not an extraction test. Python's standard JSON reader counted nested elements in both bundled examples. With `[hospital-basic.json, hospital-detailed.json]` in that input order, `file_id` would be 1 and 2. The basic example has two services, two charges, two codes, and two payer terms. The detailed example has four services, five charges, seven codes, seven payer terms, one drug object, one root modifier, two locations, two addresses, two NPIs, and one contract provision. Its first service has two charge contexts and its next three have one each, giving proposed detailed charge keys `(2,1,1)`, `(2,1,2)`, `(2,2,1)`, `(2,3,1)`, `(2,4,1)`. Its payer terms include dollar, percentage, and algorithm disclosures. Root location/address arrays pair by position; repeated NPIs and optional contract provisions retain their own occurrence positions. These paths map to the model without a cross-product or invented source relationship. The Stage 1 fixtures specifically expose unequal location/address lengths and ambiguous modifier definitions, so the proposed positional full join and unique-only modifier link are necessary. This trace covers representative root, nested, repeated, and optional paths but does not verify complete fields, malformed-input policy, or engine resource use.

## Questions for Increment 2.2

1. Can the native JSON extension be made available reliably in the package's supported execution environments, including offline use? Can its reader ingest realistically large **single-root** HPT files, including files above its default `maximum_object_size`, with workable memory, elapsed time, and temporary disk use? Does it require explicit tuning or a different native reader shape? Does it retain the root without impractical repeated parsing?
2. On the bundled examples, do `json_each` positions and parent keys yield the expected representative counts, sibling separation, and distinct dollar/percentage/algorithm values after persistence? Can unequal paired root arrays and unique-only modifier linking be represented as planned?
3. Do temporary service/charge stages reduce repeated traversal enough to justify their storage and creation cost, and can their spill behavior stay within reasonable temporary disk use?
4. Can the output be reopened after disconnect with all intended relation definitions, including typed empty optional relations? Which `DECIMAL` and timestamp choices preserve representative values and R round-trips?
5. If native ingestion fails on a meaningful large-file case, what is the narrowest incremental or batched input route that preserves source positions and lets SQL perform the same transformations and DuckDB persist the output? What dependency and maintenance cost does it add?

## Recommendation and limits

Proceed to Increment 2.2 with R orchestration, native DuckDB JSON ingestion as the first candidate, SQL expansion at natural grains, optional connection-local stages, and direct file-backed DuckDB materialization. This is a reviewable **proposal**, not an approved change to `dev/architecture.md` or a demonstrated large-file solution. The blocked local JSON extension probe limits empirical evidence to static model/example review and current official documentation. Increment 2.2 must obtain practical representative and large-file evidence before this direction is finalized. Public APIs, full processing metadata and diagnostics, failure/transaction policy, and complete extraction are outside this assessment.

## Sources and reproducibility

- Pinned CMS [JSON schema V3.0.0](https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/schemas/V3.0.0_Hospital_price_transparency_schema.json) and [data dictionary v3.0](https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/README.md); the exact pinned paths are defined by [`mrf_specification()`](../../R/mrf-specification.R) and used in the [Stage 1 model](../../vignettes/data-model.Rmd).
- DuckDB 2.0: [JSON loading](https://duckdb.org/docs/2.0/data/json/loading_json), [JSON functions](https://duckdb.org/docs/2.0/data/json/json_functions), [unnest](https://duckdb.org/docs/2.0/sql/query_syntax/unnest), [CREATE TABLE and temporary tables](https://duckdb.org/docs/2.0/sql/statements/create_table), [connections](https://duckdb.org/docs/2.0/connect/overview), [R client](https://duckdb.org/docs/2.0/clients/r), [types](https://duckdb.org/docs/2.0/sql/data_types/overview), [timestamps](https://duckdb.org/docs/2.0/sql/data_types/timestamp). Reviewed 2026-11-30.
- [DuckDB R package connection reference](https://r.duckdb.org/reference/duckdb.html) and [DBI transaction specification](https://dbi.r-dbi.org/articles/spec), reviewed 2026-11-30.
- Local artifacts: [`hospital-basic.json`](../../inst/examples/hospital-basic.json), [`hospital-detailed.json`](../../inst/examples/hospital-detailed.json), [development plan](../development-plan.md), and [development record](../development-record.md). The failed bounded probe used installed DuckDB 2.0.0/DBI 1.3.0 and the detailed example; it made no repository changes.
