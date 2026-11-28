# cmsmrf Architecture

- Target package version: 0.0.1
- Architecture status: **Proposed for review; not approved or implemented**
- Last updated: 2026-11-28
- Target specification family: CMS Hospital Price Transparency (HPT)
- Target physical format: JSON only
- Development reference: CMS JSON schema V3.0.0 and JSON data dictionary v3.0, repository commit `6855f04377ec6e87f88798cd618a27a826eebd2a` (reference date 2026-11-27)

## Purpose and the smallest useful release

`cmsmrf` is for analysts, researchers, data scientists, and downstream developers who need to understand and work with published healthcare pricing disclosures. The specification drives the package, but interpretable and analyzable data is the goal. A useful v0.0.1 would let a user discover the package's CMS reference and data model, inspect an HPT JSON MRF, turn one or several such files into a documented relational representation, identify consequential extraction limits, and query that representation from R. It would not perform healthcare economic interpretation for the user.

**Established scope:** v0.0.1 targets HPT files encoded to the current JSON v3 specification. CSV tall and wide, Transparency in Coverage, other CMS specification families, and comprehensive historical version support are deferred. The package currently has development infrastructure only; none of the capabilities or illustrative interfaces in this document exists yet. [Package direction](../AGENTS.md), [structure assessment](assessments/20261127-hpt-specification-structure.md).

**Proposed product boundary:** The central operation is source-faithful extraction of one or more published JSON MRFs into relational data that can be queried without loading the entire disclosure into R memory. A lightweight specification reference, model documentation, inspection, and an extraction report support that operation. No authoring, CMS compliance certification, automatic specification downloads, longitudinal ingestion platform, price normalization, benchmarking, or service-identity resolution is proposed.

## Architecture at a glance

```text
CMS JSON v3 schema + dictionary (development reference, documented in package)
                         │ informs model, extraction, tests
Published HPT JSON MRF(s) │
            │            ▼
            └──► streaming JSON reader ─► source-aware extraction ─► one SQLite file
                         │                     │                         │
                         └──► inspection/report ┘                         └──► DBI/SQL or small R query results
```

The CMS materials define the expected meaning and nesting; they are not downloaded or interpreted dynamically when a user parses a file. The same source traversal should supply inspection facts and extraction diagnostics so a normal parse does not require a separate complete inspection pass. The SQLite file is the proposed *physical* access mechanism; the logical model is the documented meaning, grain, and relationships of the extracted data. [JSON schema][json-schema], [JSON dictionary][json-dict], [structure assessment](assessments/20261127-hpt-specification-structure.md).

## Reference specification and its lifecycle

Use a single package-maintained, ordinary R value as the code-level source of truth for the reference information. An illustrative `mrf_specification()` function would return a plain named list containing `family = "Hospital Price Transparency"`, `format = "JSON"`, schema version `3.0.0`, dictionary version `3.0`, reference date `2026-11-27`, CMS as source organization, the [CMS repository][repo], the full commit above, and links to the pinned [schema][json-schema] and [dictionary][json-dict]. Package help and the model guide should cite the same snapshot and be reviewed when that value changes; no custom documentation generator is needed. A simple list is sufficient; no custom class, registry, or artifact-level revision framework is needed.

The commit identifies the examined CMS repository state, while the CMS version labels identify the intended technical materials. They serve different purposes. The file's declared `version` is recorded as source data, not taken as proof of conformance: the v3 schema itself does not restrict it to `3.0.0`. The package should state precisely which reference it was built and tested against. A later CMS change is assessed during package development; material changes lead to deliberate updates of the reference, model, extraction, documentation, and tests. There is no runtime automatic adoption and no promise to retain parallel engines for every past version. [Ecosystem assessment](assessments/20261127-cms-specification-ecosystem.md), [JSON schema][json-schema].

The proposed release **references** CMS artifacts rather than bundling copies. This keeps the package independent of network access during use and avoids an unnecessary redistribution decision while the repository's artifact rights remain unresolved. Package functionality still needs focused fixtures derived from the reference. Revisit bundling only if implementation demonstrates that references and small independently authored fixtures are insufficient. [Structure assessment](assessments/20261127-hpt-specification-structure.md).

## Proposed logical relational model

The model describes *disclosed source records and their explicit relationships*, not unique real-world hospitals, services, codes, payers, or contracts. The JSON v3 schema has one file root, a `standard_charge_information[]` array, code and charge arrays under each service entry, and payer entries under charge objects. Its modifier descriptions are a separate optional root array. That nesting is the basis for the following candidate grains. Names are illustrative; detailed columns and keys remain to be finalized through implementation. [JSON schema][json-schema], [JSON dictionary][json-dict].

| Candidate relation | One record represents | Source relationship and information to retain |
| --- | --- | --- |
| File context | One parsed source MRF | Source locator, hospital name, declared version, update date, licensure, attestation, attester, and processing provenance. Multiple location names, addresses, and type 2 NPIs retain their original sequence; no service-to-location link is invented. |
| Service disclosure | One `standard_charge_information[]` element | Description and optional drug information; source array index; belongs to exactly one source file. Repeated descriptions and codes remain separate records. |
| Billing code | One `code_information[]` element | Code and type plus its source array index; belongs to one service disclosure. A code value is not a service key. |
| Charge context | One `standard_charges[]` element | Setting; gross, discounted cash, minimum, maximum, notes, and relevant optional context; source array index; belongs to one service disclosure. Multiple charge contexts remain distinct. |
| Payer term | One `payers_information[]` element | Payer and plan labels, methodology, negotiated dollar/percentage/algorithm fields, allowed-amount median/percentiles/count, payer notes, and source array index; belongs to one charge context. A range-valued `count` is retained as reported. |
| Modifier description and payer detail | One `modifier_information[]` element and each nested payer explanation | Modifier code, description, setting, payer/plan details, and source positions. Optional charge-level `modifier_code[]` values remain explicit references; resolve them to descriptions only when the source makes the match unambiguous. |
| Other file-level context | A location/address/NPI entry or optional contract provision | Preserve the reported granularity and order, rather than forcing a one-to-one location–NPI or service–location mapping. |

Package-generated identifiers should be stable **within an extracted result**, scoped by a file identifier, and derived from source containment/position or assigned during extraction. They are technical relationship keys, not CMS identifiers and not assertions of cross-file equivalence. A collection contains distinct file records even when two files report the same hospital, code, or payer name. The architecture does not require a global service catalog or payer master table. A database may use simple integer keys and foreign keys, but their exact definitions are implementation details.

The model contract should live primarily in ordinary package documentation: a concise model guide describing each output's grain, important fields, relationships, null/missing semantics, and analytical cautions. Extraction code and focused tests enforce that contract. A public `mrf_model()` introspection API or executable schema language is not proposed for v0.0.1; review it later if documented tables prove insufficient for users. The guide should be readable before any MRF is supplied and should clearly mark where `cmsmrf` makes a modeling choice rather than reproducing a CMS requirement.

## Parsing, inspection, and physical output

**Proposed output:** Create one local SQLite database per parse invocation, containing the logical relations and a concise file-level processing report. The same operation accepts a single path or a vector of paths; a vector creates distinct file records in one result. SQLite is a serverless, transactional, disk-backed relational file and is directly accessible in R through DBI/RSQLite. This makes joins and selective queries possible without materializing every extracted row as an R object. It adds database dependencies and requires users to understand a small amount of SQL or DBI; those costs are justified here by the combination of relational data and potentially large MRFs. Plain in-memory data frames would be easier for small inputs but cannot be the sole credible large-file output; separate CSV files weaken typed relationships and transactional per-file integrity. The architecture does not include alternate backends or a storage adapter layer. [SQLite][sqlite], [RSQLite][rsqlite], [DBI][dbi].

**Proposed extraction path:** Read a JSON source incrementally, identifying each complete top-level service entry and processing its nested codes, charges, and payer terms before moving to the next. Write bounded batches to the database; do not parse the whole MRF into a single R list or accumulate all output rows in memory. Handle root metadata and optional modifier information regardless of their order in the JSON document. A single unusually large service entry or deeply nested extension may still exceed ordinary memory; the parser choice and real-file testing must establish practical limits. This is a required processing *shape*, not a claim that an existing R JSON library already supports it for arbitrary nested MRFs. Selection of a suitable streaming parser is an early feasibility decision during implementation, with correctness on escapes, numbers, ordering, and nested values tested before public behavior is promised.

Treat each input file as an atomic unit for extraction: a failed file must not leave apparently complete relational rows. A multi-file run may retain successfully completed files, but must return an explicit per-file success/failure report; the exact recovery behavior for malformed files is deferred. Refuse silent fallback from an unsupported declared version or unrecognizable structure to v3 interpretation. Distinguish an unsupported source from a v3 source with nonfatal irregularities. These policies protect traceability without making every CMS form deviation fatal.

**Inspection:** A proposed `mrf_inspect(path)` would report source location/size, hospital and declared-version metadata where readable, and high-value structural or information-availability findings. Some facts may require scanning the full JSON document because property order is unrestricted; inspection should say when it performs a full scan rather than promise cheap random access. Parsing should return the same basic summary and extraction counts so a user need not inspect and parse in separate passes. No expensive, independent preflight validation pass is required. A minimal inspection report is more useful than many specialized wrappers around generic queries.

**Access and exploration:** The parse result can be an ordinary R list containing the database path and a compact per-file report; the extracted records live in SQLite. Users can open it with DBI, list tables, perform selective SQL joins, and collect manageable query results as ordinary R data frames. Package documentation should show common queries and explain their grains. The parse report can include source-entry, charge, payer-term, and issue counts, plus which price representations are present. Further descriptive operations should be added only where they remove real friction beyond normal SQL/R, not because every possible count needs a package function. Neither price comparisons nor cross-hospital benchmarking are part of this release. [DBI query documentation][dbi-query].

The following is **illustrative workflow syntax**, not an implemented or finalized API:

```r
mrf_specification()                          # identify the package reference
vignette("data-model", package = "cmsmrf")   # read grains and relationships
preview <- mrf_inspect("hospital-a.json")   # optional source inspection
result <- mrf_parse(c("hospital-a.json", "hospital-b.json"),
                    output = "hpt.sqlite")   # one relational result, two source files
con <- DBI::dbConnect(RSQLite::SQLite(), result$database)
DBI::dbListTables(con)                       # choose a documented relation
DBI::dbDisconnect(con)
```

Function names, signatures, result fields, table names, and the exact report structure are proposals for review. The actual package still has no such functions. A user can query only a needed subset into R, while retaining the database file for later work. The package does not crawl for hospital files, deduplicate hospitals, or maintain a historical warehouse.

## Fidelity and proportionate file assessment

Preserve source record boundaries and explicit nesting. Keep separate fields for gross, cash, negotiated dollar, negotiated percentage, negotiated algorithm, de-identified bounds, and historical allowed-amount statistics; never coerce one into another as a convenience. Keep code types, drug units, setting, methodology, modifiers, notes, optional contract context, source positions, and missingness. The dictionary's `count` may be `"0"`, `"1 through 10"`, or an integer string, so do not model it as an ordinary numeric count without retaining the reported form. Repeated billing codes are separate disclosures. Neither source fidelity nor analytical usability requires byte-for-byte JSON reconstruction, but omissions and transformations with possible analytical effect must be visible. [JSON dictionary][json-dict], [structure assessment](assessments/20261127-hpt-specification-structure.md).

Recognized v3 optional fields should be included where they carry meaningful context. Hospital-created or unfamiliar fields cannot be silently treated as known CMS fields; record their source paths and whether their values were retained or omitted. Whether raw unknown fragments need a small side relation is an implementation decision informed by representative files. Do not generate a universal extension framework solely because the schema permits additional properties.

Assessment should distinguish: (1) syntax or structure that blocks trustworthy extraction, (2) processable data with interpretation or relationship limits, and (3) other specification deviations that do not materially affect the intended extraction. A concise report should associate issues with a source file and, where available, a JSON path or extracted record. Recover usable information when feasible without silently repairing or inventing it. This is an analytical extraction report, not a CMS conformance verdict or a claim about legal compliance. [Structure assessment](assessments/20261127-hpt-specification-structure.md), [CMS validator guidance][validator-guidance].

## Package organization, documentation, and testing

Use conventional R package source files organized by responsibility: one small reference-information definition, the source reader and extraction logic, output-writing helpers, and user-facing inspection/parsing functions. These are code responsibilities, not required directories, modules, or classes. Keep the documented logical model independent of SQLite-specific implementation details so the meaning of extracted data is clear, while implementing only this one physical output. Do not add a generic format handler, plugin system, schema compiler, or object hierarchy.

No dependency is added by this proposal. **Recommended for later approval:** DBI and RSQLite for the disk-backed relational output. A JSON reader able to traverse a large nested v3 file incrementally is necessary, but naming a package now would overstate evidence; evaluate available libraries against the actual CMS shape and small/large fixtures before selecting one. The dependency choice must weigh installation burden and transitive dependencies against correctness and bounded-memory extraction. Avoid extra dependencies for documentation, progress displays, or generic data manipulation unless a concrete need appears. [RSQLite][rsqlite], [DBI][dbi], [JSON schema][json-schema].

Use roxygen2 help for public functions, a model guide/vignette for the relational contract and interpretation cautions, and a short end-to-end article showing inspection, extraction, DBI access, and source provenance. Keep README and pkgdown consistent with what has actually been implemented. Tests should use small, purpose-built v3 fixtures derived from the CMS reference and official examples, covering multiple codes/charges/payers, repeated code values, missing optional fields, modifiers, dollar versus non-dollar terms, unknown attributes, and multi-file isolation. Check extracted counts and relationships, preservation of reported values, failure/rollback behavior, and useful diagnostics. Focused tests with real hospital files can establish practical irregularities and scale without committing large MRFs to the repository. Detailed fixtures and benchmarks belong to development work, not this architecture document.

The current README and DESCRIPTION still use the foundation's broad “validating” wording. This proposal limits assessment to extraction and analytical interpretation; user-facing metadata should be reconciled with the approved scope when functionality is implemented. They are intentionally unchanged in this task.

## Decision record and open work

| Status | Decision or question | Reason / next evidence |
| --- | --- | --- |
| **Established input** | v0.0.1 is HPT JSON v3 only; downstream analytical consumption is the purpose. | Explicit project direction; CSV and other families remain out of scope. |
| **Proposed for approval** | Use a documented source-entry relational model with file-scoped technical IDs and explicit source positions. | Mirrors CMS JSON containment without declaring service, code, or payer identity across entries or files. |
| **Proposed for approval** | Use one SQLite output per parse invocation, with vector input paths and per-file atomic extraction/reporting. | One practical route for both single and multiple large files, selective R access, and relationship integrity. |
| **Proposed for approval** | Expose a plain-list reference-specification function and concise inspection/parsing interfaces; document the model rather than adding model introspection. | Makes the reference and outputs understandable with few public concepts. Names and signatures remain illustrative. |
| **Implementation feasibility gate** | Select and test an incremental JSON reader for the nested top-level service array and optional root fields. | The architecture's memory behavior depends on this; official examples are too small to prove scale. |
| **Implementation detail** | Final relation/column names, keys, SQL indexes, field types, batch sizes, JSON path encoding, issue codes, and exact unknown-field handling. | Establish through focused fixtures and tests, preserving the stated grains and fidelity rules. |
| **Implementation detail** | Behavior for malformed input, version mismatch, duplicate input files, output collision, and multi-file partial success. | Make explicit before release; do not silently claim complete extraction. |

The consequential recommendations made here without an earlier explicit choice are **SQLite as the sole physical output** and **file-scoped source-entry identity as the logical basis**. They are reviewable proposals, not approvals. The corresponding tradeoffs are a database dependency and SQL-facing workflow, and a model that preserves disclosures without solving real-world service identity. The parser's ability to process realistic MRFs incrementally is the main unresolved feasibility risk. No separate broad assessment is presumed necessary; targeted implementation research and tests can resolve it.

## Supporting evidence

- [CMS specification ecosystem assessment](assessments/20261127-cms-specification-ecosystem.md): reference identity, publication/version limits, and evolution.
- [HPT specification structure assessment](assessments/20261127-hpt-specification-structure.md): JSON nesting, pricing meanings, source fidelity, and cross-format boundaries.
- [CMS HPT repository][repo], [V3.0.0 JSON schema][json-schema], and [v3.0 JSON data dictionary][json-dict]: development reference named above.
- [SQLite][sqlite], [RSQLite][rsqlite], and [DBI][dbi]: evidence for the proposed physical output and R access path.

[repo]: https://github.com/CMSgov/hospital-price-transparency
[json-schema]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/schemas/V3.0.0_Hospital_price_transparency_schema.json
[json-dict]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/README.md
[validator-guidance]: https://www.cms.gov/files/document/webinar-hospital-price-transparency-cy2026-opps-asc-final-rule-slides.pdf
[sqlite]: https://www.sqlite.org/about.html
[rsqlite]: https://cran.r-project.org/web/packages/RSQLite/index.html
[dbi]: https://dbi.r-dbi.org/reference/DBI-package.html
[dbi-query]: https://dbi.r-dbi.org/reference/dbGetQuery.html
