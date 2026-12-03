# cmsmrf Architecture

- Target package version: 0.0.1
- Architecture status: **Approved**
- Last updated: 2026-12-02
- Target specification family: CMS Hospital Price Transparency (HPT)
- Target physical input format: JSON only
- Development reference: CMS JSON schema V3.0.0 and JSON data dictionary v3.0, reference date 2026-11-27, repository commit `6855f04377ec6e87f88798cd618a27a826eebd2a`

## Purpose and release boundary

`cmsmrf` helps analysts, researchers, data scientists, and downstream developers understand and work with published healthcare pricing disclosures. **The specification drives the package, but interpretable and analyzable data is the goal.** The complete v0.0.1 product should identify its CMS reference, explain its relational model, provide small example MRFs, inspect supported JSON sources, and transform one or more such sources into a documented, persistent DuckDB database. Users then work with that database through ordinary SQL and R tools. The database, rather than an R return object or an analytical dashboard, is the primary operational deliverable.

**Established scope:** v0.0.1 targets HPT files encoded to the JSON v3 reference above. CSV tall and wide, Transparency in Coverage, other CMS specification families, and comprehensive historical version support are deferred. Dedicated package-specific analytical exploration functions are also deferred; a usable relational database and illustrative queries meet the initial access goal. The static reference accessor, complete logical model documentation, lightweight one-file inspection, and a persistent extraction path for the approved HPT JSON v3 source model and one or more ordered files are implemented, including file-byte SHA-256 provenance and reactive diagnostics. Stages 4–6 completed integrated extraction, public workflow, and release-readiness verification. The verified `0.0.1` source has been published as a versioned GitHub release, and the repository has returned to `0.0.1.9000` development. CRAN submission is optional and did not occur for this release; the previously accepted DuckDB submission uncertainties remain relevant only if that pathway is pursued. [Package direction](../AGENTS.md), [structure assessment](assessments/20261127-hpt-specification-structure.md), [operational assessment](assessments/20261201-hpt-extraction-operational-assessment.md).

The package is an accelerator to downstream analysis. It does not author hospital files, certify CMS compliance, download or synchronize specifications, collect an operational MRF archive, resolve real-world hospital/service/payer identities, normalize prices into comparable amounts, or perform benchmarking and economic modeling.

## Architecture at a glance

```text
CMS JSON v3 schema + dictionary ──► documented reference and logical model
                                           │ informs extraction and tests
Published HPT JSON MRF(s) ──► JSON processing ──► source-aware relational extraction
                                                        │
                                                        ▼
                                       persistent DuckDB database
                                        ├─ source-derived MRF relations
                                        ├─ processing metadata and summaries
                                        └─ consequential diagnostics
                                                        │
                             later R sessions / compatible DuckDB clients / SQL
```

The CMS artifacts guide package development; they are not fetched or interpreted dynamically for each user operation. The confirmed internal direction is R/DBI orchestration, DuckDB native JSON ingestion with explicit nested field projections, SQL expansion at source grains, and direct materialization into a persistent DuckDB file. Connection-local temporary relations are used only where they help without imposing unnecessary whole-root memory cost. This route was demonstrated on representative examples and two realistically large single-root sources; the implemented Stage 3 core also extracted both large sources together. The approved source-field and relation coverage, file-byte provenance, and reactive findings are now implemented; behavior on every source shape remains unestablished. The logical model defines the meaning and relationships of the data; DuckDB is the sole physical database output for v0.0.1. [Stage 2 feasibility assessment](assessments/20261130-hpt-processing-feasibility.md).

## CMS reference and model contract

The public `mrf_specification()` function is the package's one ordinary definition of the development reference. It returns a plain list with the HPT family, JSON format, schema version `3.0.0`, dictionary version `3.0`, reference date `2026-11-27`, CMS as source organization, the [repository][repo], the full commit above, and links to the pinned [schema][json-schema] and [dictionary][json-dict]. Help and model documentation cite the same snapshot and should be reviewed when it changes. No custom class, documentation generator, runtime registry, automatic download, or artifact-level revision system is needed.

The repository commit identifies the examined state; CMS's version labels identify the technical materials. A source MRF's declared `version` is retained as data, not treated as proof of conformance—the v3 schema permits a nonempty version string rather than enumerating `3.0.0`. Future CMS changes are assessed during package development; material changes prompt deliberate updates to the reference, model, functionality, documentation, and tests. The package need not adopt changes at runtime or keep parallel engines for every past version. [Ecosystem assessment](assessments/20261127-cms-specification-ecosystem.md), [JSON schema][json-schema].

The **authoritative logical relational contract** is in the package's `data-model` vignette, accessible without an external MRF. Its 16 relations include 12 source-derived and four package-generated relations. It states each relation's grain, fields and types, primary/foreign key relationships, CMS source basis, package-generated information, missingness, pricing meanings, and limitations. A concise native R help topic introduces and links to the vignette; the README provides orientation. One maintained high-level diagram is reused in the vignette and README. Extraction code and tests must adhere to the documented contract. Do not create an executable schema language or a dedicated model-introspection API solely to restate documentation.

The release references CMS specification artifacts without bundling them. The assessments found unresolved redistribution considerations for repository files; independently authored small examples avoid relying on permission to redistribute the official CMS example. [Structure assessment](assessments/20261127-hpt-specification-structure.md).

**Specification-assumed extraction:** For any supported CMS format, the specification's layout, property names, array and object hierarchy, and parent-child relationships are the input contract for direct extraction. The package does not independently validate every specification rule or build alternate paths to repair fundamentally nonconforming files. An unreadable source or structure that the extraction operations cannot process ordinarily receives a file-level failure through the established transaction policy. Individual missing, null, or imperfect values are different: ordinary conversion retains usable information, preserves representable text and source occurrences, and records consequential conversion loss. A missing CMS-required value need not fail an otherwise processable file; an unexpected but representable value need not be rejected. Diagnostics arise from consequential circumstances encountered in extraction, not a separate compliance pass. Unknown fields outside the approved model can ordinarily be ignored. A `success` outcome means the implemented extraction completed, not CMS conformance or perfect values. These principles apply beyond the first HPT JSON v3 implementation.

## Source-aware relational information

The model represents *published disclosures and explicit JSON relationships*, not unique real-world hospitals, services, codes, payers, plans, or contracts. The reference schema nests `code_information[]` and `standard_charges[]` beneath each `standard_charge_information[]` service entry; a charge may contain `payers_information[]`. Modifier descriptions form a separate optional root array. The source grains appear conceptually below; the authoritative relation and column definitions are in the package's `data-model` vignette. [JSON schema][json-schema], [JSON dictionary][json-dict].

| Source concept | One record represents | Relationship and context to retain |
| --- | --- | --- |
| File and hospital context | One attempted input in `source_file`, with disclosed hospital metadata in `mrf_file` when materialized | Filename, available byte size and SHA-256 provenance, and file-scoped identity; hospital name, update date, declared version, licensure, attestation, and attester. Location names and addresses are paired by reported position, retaining either value if the other is absent. Type 2 NPIs retain their sequence without invented service-to-location or location-to-NPI links. |
| Service disclosure | One `standard_charge_information[]` element | Description, optional drug information, source position, and its file. Repeated descriptions and billing codes remain distinct entries. |
| Billing code | One `code_information[]` element | Code, code type, position, and parent service disclosure. A billing code value is not a service identifier. |
| Charge context | One `standard_charges[]` element | Setting; gross, cash, de-identified bounds, notes, optional modifiers/context, position, and parent service disclosure. |
| Payer term | One `payers_information[]` element | Payer/plan labels, methodology, negotiated dollar/percentage/algorithm forms, historical allowed-amount statistics and count, notes, position, and parent charge context. |
| Modifier description and payer detail | One `modifier_information[]` element or nested payer explanation | Modifier code, description, setting, payer/plan details, and source positions. Charge-level `modifier_code[]` values remain explicit references; a link to a modifier description is made only when unambiguous. |
| Other file context | A reported location/address position, NPI, or optional contract provision | Original granularity and order, without inferring unsupported identity or applicability. |

**Input-count invariance:** The number of input files determines the database's contents, not its structure. A single-file extraction uses the same logical model, tables, columns, key definitions, relationships, and processing-metadata and diagnostic structures as a multiple-file extraction. Source-file identifiers such as `file_id` remain present wherever the model requires them, including in a single-file database; file-scoped record identities and relationships remain intact. Relations for optional source information retain their defined structure even when they contain no records.

**Technical keys:** The documented model assigns compact integer `file_id` values by attempted-input order and child IDs by source-relative positions. A charge key has separate `file_id`, `service_id`, and `charge_id` columns; a payer term adds `payer_id`. Use ordinary relational keys and explicit links rather than concatenated text identifiers. Stage 3 implemented the positional assignment and primary/foreign key constraints.

These identifiers distinguish attempted files and extracted *source records* within one database; they are neither CMS IDs nor globally persistent real-world identities. If source order and file assignment are unchanged, position-derived identifiers should be reproducible. They need not remain stable when files are reordered or entries inserted, and identical-looking entries must not be collapsed. No UUID, content-derived record ID, cross-file identity resolution, or global catalog is required. `source_file.sha256` fingerprints obtainable supplied file bytes before extraction and survives file-specific rollback. It is not a record key or a deduplication instruction. Supplied files are assumed unchanged during processing.

## DuckDB database and extraction

**Established physical output:** A parse operation creates one persistent, disk-backed DuckDB database for either one source path or a collection. The database must remain understandable and queryable after the R session ends, without the original return object, source JSON files, original working directory, or continued use of `cmsmrf`. A user can revisit or transfer it to another analytical project and open it with a compatible DuckDB client. Package documentation should explain how to do this using DuckDB and DBI, including selective queries that return manageable R data frames. Do not add another public output format or a generic backend adapter. [DuckDB R client][duckdb-r], [DuckDB persistence][duckdb-connect].

The database contains three conceptual information categories:

1. **Relational MRF data:** source-derived file, service, code, charge, payer, modifier, and contextual information represented by the documented model.
2. **Processing metadata and per-file summaries:** `database_metadata` holds creation and package/CMS reference context; `source_file` inventories attempted inputs by filename, byte size, SHA-256, and terminal success/failure; `file_summary` counts materialized rows in each source relation for successful files.
3. **Consequential diagnostics:** `diagnostic` contains file-associated findings and an instance-specific JSON path where applicable, not one row for every clean source item.

The logical tables, fields, and keys are defined in the model vignette; Stage 3 implemented the corresponding physical DuckDB structure and constraints. Important provenance and processing outcomes must reside in the **database itself**, not only in console messages or an ephemeral return list. A failed source must not leave apparently complete analytical rows. The verified per-file transaction retains the failed attempt and completed files while rolling back incomplete source rows and summaries. This is one extraction operation, not an operational ingestion or historical warehousing system.

**Established internal processing direction:** R coordinates input order, file provenance, the DBI connection, progress, and outcomes. DuckDB reads each JSON root through its native `read_json()` facility with explicit projections of the fields needed at each natural source grain. SQL expands nested `LIST`/`STRUCT` values with `unnest()` and one-based `generate_subscripts()` positions; source-relative keys and parent keys are carried into typed persistent relations. Codes, charges, payer terms, and other sibling arrays are expanded independently. Optional and dictionary-defined information and distinct price forms retain the scopes specified by the logical model. The output database is written directly by DuckDB and reopened through an independent connection. This route keeps large data inside the engine and did not require a second database, Parquet intermediate, or separate JSON parser in Stage 2. [Stage 2 feasibility assessment](assessments/20261130-hpt-processing-feasibility.md), [DuckDB JSON documentation][duckdb-json].

The feasibility probe found that holding a very large root as one temporary `JSON` value and laterally expanding its service array exhausted a 2 GB and then a 4 GB DuckDB memory limit on one real file. Explicit typed projection of the needed nested fields processed that file and a second real source under a 2 GB limit. Therefore whole-root `json_each()` is not the default large-file path; JSON functions may still be useful for bounded context. Temporary relations remain internal and conditional on demonstrated benefit. The completed extractor processed the same 160,583,311- and 211,734,650-byte sources together in 195.317 seconds and produced a 193,998,848-byte persistent database; current peak memory was not obtained because the measurement wrapper could not access kernel statistics. The projected reader sets `maximum_object_size` to source bytes plus 1,024 and rejects a bound above 4,294,967,295 bytes. That guard is not a demonstrated supported size. Behavior for larger or differently shaped sources and first-use or offline JSON-extension availability remain open. [Operational assessment](assessments/20261201-hpt-extraction-operational-assessment.md).

**Inspection and reuse of work:** `mrf_inspect(path)` returns a small source overview: file identity and bytes, root hospital/update/version facts, root-array counts, and selected optional-field availability. It does not create a persistent database or enumerate prospective relational rows. Inspection and extraction share the projected JSON reader and root-context query; parsing requests only the root attributes it needs and does not run a separate inspection pass. Some inspection facts may require a full scan because JSON property order is unrestricted; do not imply it is always cheap. The inspection result identifies an unsupported declared version, while parsing rejects it as a failed supported-source attempt. The existing file-level failure behavior covers malformed inputs that prevent extraction; sophisticated partial-source recovery is outside the approved scope.

## Processing feedback, summaries, and diagnostics

A potentially long parse should communicate meaningful activity: output database identity, CMS reference, number of files, current file, major processing phases, trustworthy progress or counts when available, file-level outcomes, and a final summary. Messages should be readable, avoid per-record noise, and be suppressible for automated use. Do not promise percentages or time estimates that the implementation cannot determine reliably, or add a logging framework without a demonstrated need.

Console feedback, persistent per-file summaries, and persistent diagnostics have distinct roles. **Every attempted file** has a terminal `success` or `failed` outcome even if no issue is found. Each successful file has one materialized row count for each of the 12 source relations, including zero counts; failed files have no such summaries. A diagnostic explains consequential conversion loss, an unresolved modeled relationship, or a processing failure encountered in ordinary extraction. Each finding has a file ID, file-scoped diagnostic ID, optional JSON instance path, and explanatory message. Do not add an independent validation pass, severity or compliance scoring, exhaustive missing-value reports, or a diagnostic rule engine.

An empty diagnostic relation means no findings were recorded; it does **not** certify complete CMS conformance or legal compliance. Distinguish failures blocking trustworthy extraction from nonfatal findings. Preserve reliably usable source information where possible without silently repairing or reinterpreting it. Keep diagnostic collection proportionate to consequential findings observed in real processing; collect during extraction when practical rather than rescanning large files merely to populate them. [Structure assessment](assessments/20261127-hpt-specification-structure.md), [CMS validator guidance][validator-guidance].

## Bundled examples and user workflow

Include the two independently authored, fictional, schema-validated HPT JSON v3 MRFs in `inst/examples/`: `hospital-basic.json` for a short introductory disclosure and `hospital-detailed.json` for repeated structures, distinct pricing forms, modifiers, and optional context. They are user-facing educational files, distinct from focused internal fixtures in `tests/testthat/fixtures/`. Hospital, payer, and price information is fictional. Keep them aligned with the selected CMS reference without building a CMS compliance engine.

Stage 5 includes a real-world Aspirus tutorial as a website-only article. Its source discovery, acquisition, extraction, and computed results demonstrate the general package workflow; the article does not add Aspirus-specific package behavior, ship an installed vignette, or require large local source files or a database for routine package and website builds.

Users must be able to locate and read the bundled JSON, inspect it with ordinary package functionality, parse it with the **same** operation used for external MRFs, create a small DuckDB database, inspect the model, and compare source values with extracted records. Do not ship a prebuilt example database as the primary mechanism: generating it through real extraction keeps the demonstration aligned with current behavior. The documented `mrf_example()` accessor locates installed sources; users create and open databases through `mrf_parse()`, DBI, and DuckDB. Do not create a separate example-processing path. Official CMS examples may inform authored examples but should not be bundled without resolving redistribution terms. [Structure assessment](assessments/20261127-hpt-specification-structure.md).

The four-function public interface is `mrf_specification()`, `mrf_example(name = NULL)`, `mrf_inspect(path)`, and `mrf_parse(path, output, quiet = FALSE)`. The example accessor returns installed fictional JSON paths; inspection returns a source overview; parsing writes a persistent DuckDB file and returns its path invisibly. The following illustrates the established public workflow:

```r
# Learn and try the complete workflow using fictional bundled sources.
mrf_specification()
vignette("data-model", package = "cmsmrf")
examples <- mrf_example()
mrf_inspect(examples[1])
example_result <- mrf_parse(examples, output = "example.duckdb")

# Apply the same extraction to an external source or a collection.
source_result <- mrf_parse(c("hospital-a.json", "hospital-b.json"),
                           output = "hospitals.duckdb")
con <- DBI::dbConnect(duckdb::duckdb(), dbdir = "hospitals.duckdb",
                      read_only = TRUE)
DBI::dbListTables(con)             # includes data, summary, and diagnostic relations
DBI::dbDisconnect(con)
```

A user can reopen the database in a later session or compatible tool and query only needed records. Package documentation gives grain-aware SQL examples. Specialized package functions for exploring, aggregating, comparing, or reporting database contents are **outside** v0.0.1 unless a later release demonstrates a benefit over ordinary SQL and R. The example accessor and introductory workflow are established; the table definitions are in the authoritative model vignette.

## Fidelity, organization, and dependencies

Retain distinct source fields for gross and cash charges, negotiated dollar/percentage/algorithm forms, de-identified bounds, historical allowed-amount statistics, code types, setting, drug units, methodology, modifiers, notes, and missingness. The dictionary's `count` can be `"0"`, `"1 through 10"`, or an integer string; preserve its reported form. Multiple identical-looking disclosures remain separate. Preserve model-listed optional and dictionary-defined fields even when the schema does not enumerate them. Unknown hospital-created fields outside the approved model can ordinarily be ignored; do not scan recursively for them. Fidelity concerns meaning and relationships in the approved model, not byte-for-byte JSON reconstruction. [JSON dictionary][json-dict], [structure assessment](assessments/20261127-hpt-specification-structure.md).

Use ordinary R package organization: a small reference-information definition, source inspection/extraction code, DuckDB materialization, processing feedback, and diagnostic recording. These are responsibilities, not prescribed directories, modules, or class hierarchies. The logical model stays documented independently of DuckDB's table implementation. No generic format handler, schema compiler, storage framework, or elaborate diagnostic framework is warranted.

**Dependency direction:** `duckdb` and `DBI` are the justified core runtime dependencies for the confirmed processing route and ordinary R database access. `digest` supplies portable direct file-byte SHA-256 hashing without a newer minimum R version or an external executable; it has no added package imports beyond base/recommended R facilities. The tested route needs no separate JSON parser, Parquet package, or generic storage adapter. DuckDB's standard JSON extension availability in first-use, offline, upgraded-version, and CRAN environments remains a package integration consideration; do not build custom extension machinery without evidence of need. [DuckDB R client][duckdb-r], [DBI][dbi], [Stage 2 feasibility assessment](assessments/20261130-hpt-processing-feasibility.md).

Document the CMS reference, model grains/keys, pricing interpretation, database metadata/diagnostics, example workflow, and independent DB access using conventional roxygen2 help and a model guide. The official website at <https://cmsmrf.centralstatz.com/> is built with pkgdown and published through GitHub Pages; its dedicated homepage introduces the package, while the GitHub README remains a concise repository entry point. Keep both aligned with implemented behavior. Test source relationships, repeated codes, pricing distinctions, optional content, key stability within a result, collection isolation, per-file outcomes, diagnostic meaning, and failure handling. Verify bundled examples against the chosen CMS reference and reuse them in user-facing examples; keep deliberately malformed fixtures internal. Focused realistic-source testing should establish practical resource limits without committing large MRFs. Detailed fixtures and benchmarks belong to development.

## Decisions and implementation questions

The **approved v0.0.1 target architecture** establishes the release scope and pinned CMS reference; the authoritative 16-relation logical contract, including grains, columns, source mappings, keys, relationships, processing metadata, and diagnostic structure; the two bundled example MRFs and their authored contents; source-relative integer keys; database-resident outcomes and diagnostics; readable, suppressible processing feedback; and a persistent DuckDB output for ordinary SQL/R access. The internal technical direction is also established: R/DBI orchestration, projected native DuckDB JSON ingestion, SQL extraction at source grains, and direct file-backed DuckDB materialization. The Stage 2 evidence did not justify an external Parquet intermediate or separate JSON parser. `duckdb` and `DBI` are now declared runtime dependencies.

Increment 3.1 selects `INTEGER` positional keys, `BIGINT` sizes/counts, `VARCHAR` text, ordinary double-precision `DOUBLE` numeric fields, `BOOLEAN`, `DATE`, and `TIMESTAMPTZ`, with primary and foreign keys enforced and source fields nullable. Ordinary conversion of expected numeric fields accepts convertible values, including scientific notation and numeric strings. A present value that cannot become a finite number is stored as `NULL` with a source-positioned finding while its record remains; missing optional values generate no conversion finding. This uses normal analytical numeric representation without requiring exact JSON number text. A completed extraction may therefore have diagnostics and does not certify source conformance. The implemented baseline processes ordered files sequentially in one database. Each attempted input retains its one-based file ID and inventory row, including an obtainable SHA-256 fingerprint before its file-specific transaction commits source rows, actual summaries, findings, and success together. On an extraction error, rollback removes incomplete results while retaining the inventory fingerprint and a failure diagnostic; later files continue if the database remains usable. A completed operation returns the inspectable database path even if all files fail. Ordinary file/phase/outcome messages can be suppressed with `quiet = TRUE`. The completed source extraction includes contract provisions, modifiers and their payer descriptions, exact same-file unique-only charge-modifier links, notes, billing class, and historical allowed-amount statistics. Missing or ambiguous modifier definitions retain the original reference with a `NULL` link and one finding per code and reason within a file. A successful source can have no diagnostics, without implying CMS conformance. DuckDB JSON extension availability and resource limits beyond the tested files remain practical uncertainties. They do not reopen the established contract or architecture or require speculative framework layers.

The main tradeoffs are DuckDB and a SQL-facing workflow, disk use for persistent data and any justified connection-local temporary work, and a relational model that preserves disclosures without resolving real-world identity. Compatible DuckDB tooling is needed to reopen or transfer the database; this architecture does not promise unrestricted concurrent writing or indefinite binary compatibility across DuckDB versions.

## Supporting evidence

- [CMS specification ecosystem assessment](assessments/20261127-cms-specification-ecosystem.md): CMS reference identity and evolution.
- [HPT specification structure assessment](assessments/20261127-hpt-specification-structure.md): JSON nesting, pricing meanings, source fidelity, and example-artifact considerations.
- [CMS HPT repository][repo], [V3.0.0 JSON schema][json-schema], and [v3.0 JSON dictionary][json-dict]: development reference.
- [DuckDB R client][duckdb-r], [persistent connections][duckdb-connect], [JSON documentation][duckdb-json], [Parquet documentation][duckdb-parquet], and [DBI][dbi]: relevant technology documentation.

[repo]: https://github.com/CMSgov/hospital-price-transparency
[json-schema]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/schemas/V3.0.0_Hospital_price_transparency_schema.json
[json-dict]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/README.md
[validator-guidance]: https://www.cms.gov/files/document/webinar-hospital-price-transparency-cy2026-opps-asc-final-rule-slides.pdf
[duckdb-r]: https://duckdb.org/docs/2.0/clients/r/overview
[duckdb-connect]: https://duckdb.org/docs/2.0/connect/overview
[duckdb-json]: https://duckdb.org/docs/2.0/data/json/overview
[duckdb-parquet]: https://duckdb.org/docs/2.0/data/parquet/overview
[dbi]: https://dbi.r-dbi.org/reference/DBI-package.html
