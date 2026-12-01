# HPT JSON processing and DuckDB materialization feasibility

- Assessment date: 2026-11-30
- Package development version: `0.0.0.9000`
- Target release: `0.0.1`
- Scope: Increment 2.2 practical confirmation of the [Increment 2.1 proposal](20261130-hpt-processing-architecture.md); no package extractor or public API was implemented

## Approach and execution conditions

The experiment in [`dev/processing-feasibility.R`](../processing-feasibility.R) uses R and DBI to open one file-backed DuckDB database, pass ordered file IDs and quoted paths, run native JSON reads and SQL transformations, and write selected persistent relations. It is a partial model probe: root identity, service, charge, code, payer, drug, location, contract-provision, and modifier examples are represented by typed `probe_*` tables, not a production 16-relation schema. Every output row is created by DuckDB SQL; large source arrays are never brought into R data frames. Fresh R processes reopened the databases read-only and queried them without reading the JSON files.

The user installed DuckDB's standard JSON extension outside the sandbox after Increment 2.1. Here, `json_valid()` returned `TRUE`, and `duckdb_extensions()` reported `json` loaded and installed at version `v2.0.0`. No custom installer was made. The runs used R 4.6.2, DuckDB R package 2.0.0, DBI 1.3.0, macOS on an Apple M3 Pro with 18 GB RAM, local `/tmp` storage, and DuckDB `memory_limit='2GB'` for the final large-source runs. `maximum_object_size` was set to the input byte size plus 1,024, because the [documented default](https://duckdb.org/docs/2.0/data/json/loading_json) of 16 MiB is below both real root sizes. Other reader and thread settings remained at their defaults. A Python parent process applied a 90-second wall-clock bound, sampled the DuckDB temporary directory about once per second, and recorded the R child process's peak resident set size via `getrusage`. These are observed local measurements, not general performance guarantees.

## Representative extraction and persistence

The two bundled fictional files were processed together in input order, yielding `file_id=1` for `hospital-basic.json` and `file_id=2` for `hospital-detailed.json`. After the producer connection closed, a separate read-only process returned:

| File ID | Service rows | Code rows | Charge rows | Payer-term rows | Contract-provision rows |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1, basic | 2 | 2 | 2 | 2 | 0 |
| 2, detailed | 4 | 7 | 5 | 7 | 1 |

These counts match the Stage 1 examples. The detailed file retained charge positions `(1,1)`, `(1,2)`, `(2,1)`, `(3,1)`, `(4,1)` within its file; `service_code` and `charge` were expanded independently, so the seven codes did not multiply the five charge rows. A fresh-session query found no orphan service, charge, or payer rows in the sampled relationships. Its payer terms retained five dollar, one percentage, and one algorithm disclosure in separate columns. The optional drug object, two location/address positions, and a uniquely linked charge modifier were present. The basic-only database reopened with the `probe_service_drug` and `probe_contract_provision` tables present, explicitly typed, and empty. A focused fixture run retained the unmatched second location name with a `NULL` address and left an ambiguously defined `TC` charge modifier's `modifier_id` `NULL`. An initial ad hoc fixture assertion incorrectly expected the unmatched position to be 3; inspection showed it is 2, and the corrected read-only assertion passed. No source or model defect was inferred from that test mistake.

These checks establish representative source positions, repeated/optional records, parent links, and price-form separation for the sampled fields. They do not establish complete field coverage, conformance validation, diagnostic behavior, or the full logical contract's constraints.

## Realistic single-root sources and measured resources

Both sources were linked directly from the publisher's [Aspirus Hospital Standard Charges page](https://www.aspirus.org/price-estimate), retrieved on 2026-11-30, and held only under `/tmp`. Their root headers declared JSON version `3.0.0` and `last_updated_on` `2026-04-01`. HTTP headers reported last modification on 2026-04-15. The Wausau transfer timed out after 90 seconds with about 191 MB received; one ranged resume completed it. The SHA-256 values below identify the exact downloaded bytes. No source, database, or benchmark artifact was added to the package repository.

| Hospital and direct source | JSON bytes | SHA-256 | Services | Charges | Wall time | Peak R-process RSS | Peak sampled temp disk | Closed DuckDB bytes |
| --- | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Aspirus Eagle River Hospital](https://www.aspirus.org/Uploads/Public/Documents/PriceEstimate/TransparencyFY27/390985690_1346204385_aspirus-eagle-river-hospital_standardcharges.json) | 160,583,311 | `7fcf6ece28372388e7f2ddc4d304470597051eea4fe4b2e8760b9b369f98bf81` | 370,518 | 372,690 | 22.22 s | 917,700,608 B | 0 KiB | 17,575,936 |
| [Aspirus Wausau Hospital](https://www.aspirus.org/Uploads/Public/Documents/PriceEstimate/TransparencyFY27/391138241_1558363986_aspirus-wausau-hospital_standardcharges.json) | 211,734,650 | `30e731215ce0efc264bd41a29786c20f99ab56e910d5c73330b72aec2cd6f06f` | 379,822 | 383,606 | 27.26 s | 1,257,177,088 B | 0 KiB | 17,575,936 |

The final runs materialized only sampled `probe_file`, `probe_service`, and `probe_charge` fields, so their output size is **not** an estimate for the complete 16-relation database, especially payer terms. The temporary-directory sampler saw no spill at one-second resolution; short-lived writes could have been missed. Independent read-only connections confirmed each persisted row count, service positions from 1 through the source's total, and zero sampled charge-to-service orphans. Separate native `json_array_length()` queries against each original root returned the same service totals. The run-time and RSS figures include R startup and all selected SQL operations, but not source download. Both real files come from one publisher and are meaningful large, nested, single-root examples; they do not bound behavior for other hospital systems, larger multi-gigabyte roots, malformed values, or all model fields. The probe itself guards against inputs above R's integer maximum while computing a reader limit; this is a probe constraint, not a demonstrated package size limit.

## Focused native adjustment and decision

The first candidate from Increment 2.1, `read_json_objects()` into a temporary whole-root `JSON` value followed by lateral `json_each()` over the service array, **did ingest** Eagle River's 161 MB root but failed during service expansion. DuckDB reported out-of-memory at both 2 GB and 4 GB configured memory limits. This is a consequential limitation of that observed plan under these conditions; increasing the limit alone did not remedy it. The failed output was discarded from the result comparison.

A narrower native approach succeeded without another parser: [`read_json()` with explicit projected nested columns](https://duckdb.org/docs/2.0/data/json/loading_json) reads only fields needed for each relation, and [`unnest()` plus `generate_subscripts()`](https://duckdb.org/docs/2.0/sql/query_syntax/unnest) expands the resulting `LIST`/`STRUCT` values with one-based positions. The probe reads root identity, service descriptions, and charge contexts in separate projections of the same file and writes the selected persistent tables with SQL. Re-reading the input for separate grains is a current tradeoff; batching compatible fields into a projection should be considered only if later implementation evidence justifies it. The small examples also used `json_each()` on their tiny raw roots to exercise optional and irregular-context paths. Thus the recommended architecture remains DuckDB-native JSON ingestion and SQL transformation, with **typed projection as the default large-root route** and raw JSON functions reserved for scoped needs that do not reproduce the observed whole-root expansion problem. Connection-local temporary stages are available but were not needed for the successful large-file route; no second database, external intermediate, additional parser, or generic ingestion layer was justified.

DBI and DuckDB remain the justified core runtime dependencies for implementation. Their declarations are deferred to Stage 3 package integration; `DESCRIPTION` was not changed. The JSON extension's ordinary first-use download, availability after version upgrades, offline execution, and CRAN integration deserve normal implementation attention. This assessment does not determine extension distribution policy or add installation machinery. Physical `DECIMAL(24,4)` in the prototype demonstrated representative typed output, not a final precision, scale, or invalid-cast policy. The probe's use of `TRY_CAST` for selected small-example optional fields is experimental and must not become a silent-loss production rule.

## Architecture conclusion and Stage 3 handoff

**Observed evidence supports completing Stage 2:** the adjusted native route processed and materialized selected relations from two realistically large single-root HPT files within bounded time and memory on this machine, and independent reopen checks confirmed representative source fidelity and persistence. The logical model and user-facing scope need no refinement. The approved [architecture](../architecture.md) can now identify R/DBI orchestration, DuckDB's projected native JSON reader, SQL nested expansion, and direct file-backed DuckDB materialization as the internal direction.

Stage 3 planning should implement the remaining fields and relations from the authoritative model, choose physical decimal/time and key constraints, define source-version and malformed-value handling, avoid silent cast loss, add provenance/hash and trustworthy row summaries, and establish transactional failure outcomes and proportionate diagnostics. It should verify full relation counts and resource behavior on additional source shapes as implementation expands. Those are implementation and integration questions; the present partial prototype is neither a complete extractor nor a package check. No Stage 3 work was begun here.

## Sources

- [DuckDB JSON loading and explicit columns](https://duckdb.org/docs/2.0/data/json/loading_json), [JSON functions](https://duckdb.org/docs/2.0/data/json/json_functions), [unnesting and source subscripts](https://duckdb.org/docs/2.0/sql/query_syntax/unnest), [R client](https://duckdb.org/docs/2.0/clients/r/overview), and [persistent connections](https://duckdb.org/docs/2.0/connect/overview), reviewed 2026-11-30.
- [Aspirus Hospital Standard Charges page](https://www.aspirus.org/price-estimate), accessed 2026-11-30; the two direct file links above were the sources downloaded.
- Local [logical data model](../../vignettes/data-model.Rmd), [development plan](../development-plan.md), [Increment 2.1 assessment](20261130-hpt-processing-architecture.md), and [probe code](../processing-feasibility.R).
