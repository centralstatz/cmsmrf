# HPT JSON v3 completed-extractor operational assessment

- Assessment date: 2026-12-01
- Package development version: `0.0.0.9000`
- Target release: `0.0.1`
- Scope: Increment 4.3 review of ordinary file and database behavior and one bounded, realistic two-file extraction using the completed source model, SHA-256 provenance, and reactive diagnostics

## Objective and approach

Assess whether the approved extractor remains practically usable on the same two public Aspirus HPT JSON v3 sources previously used in the [Stage 2 feasibility assessment](20261130-hpt-processing-feasibility.md) and Stage 3 integrated exercise recorded in the [development record](../development-record.md#increment-33--complete-multi-file-operation-and-verify-the-foundation). Review existing operational behavior and the previously raised minor questions without redesigning the processing architecture. This is an extraction and resource observation, not a CMS conformance audit or a general file-size benchmark.

The local copies in `/private/tmp` had the same byte sizes and SHA-256 values recorded on 2026-11-30, so comparisons below refer to identical source bytes. The sources originally came from the publisher's [Aspirus standard charges page](https://www.aspirus.org/price-estimate); no new download was needed. The actual installed `cmsmrf::mrf_parse()` processed both files in input order into one persistent DuckDB database with default feedback and no custom DuckDB memory or thread setting. It used its normal per-read `maximum_object_size` setting of source bytes plus 1,024. Sources and output stayed outside the repository. A 600-second external time limit was not reached.

The run used a MacBook Pro (Mac15,7), Apple M3 Pro with 12 cores and 18 GB physical memory, Darwin 27.2.0 on arm64, R 4.6.2, `cmsmrf` 0.0.0.9000, DuckDB R 2.0.0, DBI 1.3.0, and digest 0.6.39. Source files and output were on local `/private/tmp` storage. `system.time()` measured the complete `mrf_parse()` call, including file hashing; `/usr/bin/time` reported essentially the same wall time but failed when requesting kernel statistics under the sandbox. Thus this exercise did **not** obtain a peak resident-memory measurement. Temporary spill use was not sampled. The closed output directory contained only the persistent database.

## Operational review and focused decisions

Existing Stage 3 and Increment 4.1–4.2 tests cover single and ordered multi-file operation, repeated attempts, SHA-256 inventory, file-specific rollback and continuation, earlier successful files, all-failed returns, output and source-path protection, temporary relation cleanup, read-only reopening, and suppressible feedback. The realistic operation completed both files and the output reopened read-only after the producer connection closed. Its 16 persistent tables contained no leftover connection-local temporary relations. These observations support retaining the established transaction and cleanup approach; they do not establish behavior under every interruption or database failure.

The current-file message follows hashing. In this run the first file's message appeared within the initial one-second command yield, and the second appeared promptly after the first completed. No material feedback gap was observed at that resolution, so no progress-message change was made. A controlled unreadable temporary file caused `digest` to signal an error without a warning; the existing hash helper catches that error. No unwanted hashing warning was observed, though this is not a cross-platform guarantee. Representative malformed JSON, unsupported-version, and nonexistent-source attempts produced concise failure messages identifying the malformed byte, unsupported version, or missing local file. Retaining their first-line explanations is sufficient for the observed cases; no diagnostic payload expansion was justified.

Code inspection found an avoidable secondary-failure risk in error formatting: after testing `file.exists(path)`, the handler called `normalizePath(path, mustWork = TRUE)`, which could itself fail if the source path changed between those operations. The narrow correction uses `mustWork = FALSE` solely while replacing a full path in the diagnostic. This race was not reproduced in the realistic run. Existing focused tests subsequently verified failure outcomes, continuation, and avoidance of full path disclosure. Two comments still describing a future irregular-source policy and a temporary coverage diagnostic were corrected. No extraction SQL, physical schema, public interface, dependency, or performance path was changed.

## Realistic extraction results

Both source files declare HPT JSON version `3.0.0` and match the prior byte identities:

| Input order and source | Bytes | SHA-256 | Outcome |
| --- | ---: | --- | --- |
| 1, `cmsmrf-eagle-river.json`, [Aspirus Eagle River Hospital](https://www.aspirus.org/Uploads/Public/Documents/PriceEstimate/TransparencyFY27/390985690_1346204385_aspirus-eagle-river-hospital_standardcharges.json) | 160,583,311 | `7fcf6ece28372388e7f2ddc4d304470597051eea4fe4b2e8760b9b369f98bf81` | `success` |
| 2, `cmsmrf-wausau.json`, [Aspirus Wausau Hospital](https://www.aspirus.org/Uploads/Public/Documents/PriceEstimate/TransparencyFY27/391138241_1558363986_aspirus-wausau-hospital_standardcharges.json) | 211,734,650 | `30e731215ce0efc264bd41a29786c20f99ab56e910d5c73330b72aec2cd6f06f` | `success` |

`mrf_parse()` took **195.317 seconds** by R elapsed time; the external wrapper reported **195.45 seconds** of wall time before its kernel-statistics error. The closed DuckDB file occupied **193,998,848 bytes** (about 185 MiB). Both files had one `source_file` row and 12 actual `file_summary` rows; the database had one `database_metadata` row. Read-only reopening reported 16 persistent relations and no diagnostic rows. All 24 summary counts matched direct counts of the corresponding source relations.

| Source relation | Eagle River rows | Wausau rows |
| --- | ---: | ---: |
| `mrf_file` | 1 | 1 |
| `file_location` | 1 | 1 |
| `file_npi` | 2 | 2 |
| `contract_provision` | 0 | 0 |
| `service` | 370,518 | 379,822 |
| `service_drug` | 2,057 | 2,057 |
| `service_code` | 1,094,134 | 1,103,438 |
| `charge` | 372,690 | 383,606 |
| `charge_modifier` | 1,310 | 1,315 |
| `payer_charge` | 37,315 | 252,014 |
| `modifier` | 9 | 9 |
| `modifier_payer` | 387 | 423 |

The raw files have no named `general_contract_provisions` property, consistent with zero contract-provision rows. Both materialized `financial_aid_policy`; all charges had a `billing_class`; generic notes appeared in 366,353 charge rows in each file. Historical median and both percentile values appeared in 823 Eagle River payer rows and 6,999 Wausau payer rows. These are non-`NULL` materialized counts, not an independent source-value audit. All 1,310 and 1,315 charge modifier references respectively resolved to same-file root definitions. Focused read-only joins found zero charge-modifier-to-charge, resolved modifier, or modifier-payer parent orphans. No numeric conversion, unresolved modifier, location mismatch, provenance, or failure finding was recorded for these inputs. An empty `diagnostic` table means only that ordinary extraction encountered no reportable circumstance under the implemented policy; it is not evidence of CMS compliance.

## Interpretation and practical limits

The Stage 2 **partial probe** took 22.22 seconds for Eagle River and 27.26 seconds for Wausau separately, with peak sampled process RSS of about 0.92 and 1.26 GB and 17,575,936-byte outputs per probe. The Stage 3 **core package extractor** processed both identical files in about 147.6 seconds, reached about 1.60 GB observed process RSS, and produced a 189,280,256-byte database. This Increment 4.3 **completed extractor** processed both in 195.317 seconds and produced a 193,998,848-byte database. The additional 47.7 seconds and 4,718,592 output bytes compared with Stage 3 accompany additional fields, four populated relations, and hashing; they are not an isolated performance regression measurement. The Stage 2 partial results are even less directly comparable. Current peak memory cannot be compared because the measurement wrapper could not retrieve it. No optimization was justified by the completed run's outcome and bounded elapsed time.

The implementation reads one supported, local JSON v3 root at a time through projected DuckDB JSON operations. It computes `maximum_object_size` as source file bytes plus 1,024 and refuses a bound above 4,294,967,295 bytes; this is an implementation guard, **not** demonstrated support for all smaller roots. The observed success applies to two large single-root sources from one publisher, on the environment above. Larger or differently structured files, multi-gigabyte roots, many-file collections, first-use or offline JSON-extension availability, and memory or temporary-disk peaks of the completed extractor remain unestablished. Source files are assumed unchanged between hashing and parsing. No new arbitrary file-size limit, parser, intermediate dataset, retry, or optimization was introduced.

After the narrow failure-formatting correction, focused `mrf_parse`, multi-file, and provenance tests passed **322 expectations with zero failures, warnings, or skips**. The realistic run used the immediately preceding installed Increment 4.2 package; the correction affects only failed-file message formatting and not the successful processing route measured here. Roxygen help and the README were regenerated; a source build with vignettes succeeded. R CMD check, temporary-library installation of the final documentation revision, and another lengthy extraction were not repeated for this focused work. Integrated Stage 4 verification remains for Increment 4.4.

## Sources

- [Stage 2 HPT processing feasibility assessment](20261130-hpt-processing-feasibility.md) and [Stage 3 development record](../development-record.md#increment-33--complete-multi-file-operation-and-verify-the-foundation), including source identities and earlier measurement methods.
- Publisher [Aspirus standard charges page](https://www.aspirus.org/price-estimate) and the two source links above, as recorded when the files were originally retrieved on 2026-11-30; no live publisher check or new download was performed for this assessment.
- Current package source in `R/mrf-parse.R`, `R/mrf-parse-sql.R`, and `R/mrf-database.R`; focused tests in `tests/testthat/test-mrf-parse.R`, `test-mrf-multi.R`, and `test-mrf-provenance.R`.
