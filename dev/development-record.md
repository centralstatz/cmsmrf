# cmsmrf v0.0.1 Development Record

- Target package version: 0.0.1
- Record status: **Active**
- Created: 2026-11-29
- Last updated: 2026-11-30
- Governing architecture: [dev/architecture.md](architecture.md)
- Governing development plan: [dev/development-plan.md](development-plan.md)

## Purpose and current state

This is the living record of realized work throughout the v0.0.1 development lifecycle, including eventual CRAN publication, its matching GitHub release, and the post-release transition to `0.0.1.9000`. The [architecture](architecture.md) defines the intended product and its design commitments. The [development plan](development-plan.md) defines the approved stage sequence, proposed or approved increments, and progress status. This record captures what was actually implemented, discovered, decided, and verified. It is specific to the v0.0.1 lifecycle, not an indefinitely accumulating record for later releases.

The package foundation and CMS specification assessments are established; the target architecture, high-level development plan, and detailed Stage 1 plan are approved. Stage 1 is in progress. Increment 1.1 is the first completed functional increment; the remaining Stage 1 increments have not begun.

## Entry and maintenance conventions

- Add stage sections and matching increment subsections only when their work is realized. Use the identifiers and titles from the development plan, with actual implementation and verification dates. Do not create placeholder entries for proposed work.
- Record consequential implementation, investigation, refinement, and verification in dated entries within the corresponding increment. Additional dated entries can capture later corrections or repeated checks; an initial attempt does not establish completion.
- Include what changed and why, important files or interfaces when relevant, technical findings and dependency decisions, actual verification methods and results, deviations, errors or limitations, and implications for subsequent work. Distinguish established results from assumptions and unresolved questions. Include only applicable details, not a fixed form for every entry.
- When a stage is complete and verified, add a stage-level summary of realized outcomes, evidence against its completion criteria, consequential decisions, remaining limitations, and information needed to plan the next stage. Keep intended scope and status in the development plan; this record holds the supporting narrative and evidence.
- Maintain this document in place as work progresses. Git preserves its history. Clarify or correct entries when warranted while preserving the distinction between an earlier observation and a later finding. Avoid duplicate archives, per-iteration record files, machine-readable tracking, raw command output, code listings, and reproductions of completion reports or package documentation.

## Stage 1 — Specification reference, relational contract, and representative sources

### Increment 1.1 — Establish the static CMS reference

**2026-11-30 — implementation and verification.** The detailed Stage 1 plan was approved, and work began with this increment alone. Added `mrf_specification()` in `R/mrf-specification.R` as a zero-argument, locally evaluated function. Its one package-maintained definition returns a named list of character scalars for the HPT family, JSON format, separate schema and dictionary versions, reference date, CMS source organization, repository URL and commit, and schema and dictionary URLs. A local commit value is reused to construct both pinned artifact URLs. The function requires no source file, database, configuration, network call, or added package dependency.

The returned reference is the approved CMS JSON schema V3.0.0 and dictionary v3.0 at repository commit `6855f04377ec6e87f88798cd618a27a826eebd2a`, with package development reference date `2026-11-27`. The schema and dictionary URLs match those recorded in the approved architecture and completed assessments. The assessments reported successful retrieval of the pinned artifacts on 2026-11-27. Live availability could not be rechecked during this increment: the web fetch missed its cache and shell DNS resolution of `raw.githubusercontent.com` failed. This limits current external availability evidence, not verification of the package's approved static values.

Roxygen documentation explains field meanings, the date/commit distinction, static behavior, and the absence of individual-file conformance assessment. Roxygen 8.1.1 generated `NAMESPACE` and `man/mrf_specification.Rd`; regeneration also refreshed `man/cmsmrf-package.Rd` from the existing website URL in `DESCRIPTION`. Added `tests/testthat/test-mrf-specification.R`, which checks approved literal values and pinned URL paths independently of the function's internal variables, the plain return structure, and repeated-call consistency.

Focused `testthat::test_local()` and the full `devtools::test()` suite passed with 14 expectations and no failures or skips. `R CMD build` produced `cmsmrf_0.0.0.9000.tar.gz`; inspection confirmed `dev/` and `AGENTS.md` were excluded. Temporary-library installation, package loading, export lookup, and execution of the installed accessor passed. `R CMD check --no-manual` completed with **Status: OK**. It printed repository-index access warnings for CRAN and Bioconductor because network access was unavailable; these did not become package-check warnings or notes.

The local pkgdown build passed after pointing R to the installed Quarto Pandoc binary and installing the package in a temporary library. The rendered reference page contains the accessor and pinned commit; the existing site was restored after failed environmental setup attempts. The successful build emitted sandbox permission warnings when Sass tried to write its user cache. Earlier pkgdown attempts failed quickly because Pandoc was not on R's path, an empty temporary cache required a blocked network download, and `install = FALSE` needed an installed package. No command stalled. The working tree contains only the intended source, test, generated documentation, and development-document changes; no new dependency or pkgdown configuration change was needed.

Increment 1.1 meets its reference, documentation, testing, and package-verification criteria. The exact source-derived relational contract remains for Increment 1.2. External artifact availability may be rechecked when network access is available, but the approved reference is not changed on that basis alone. Stage 1 has no completion summary yet.

## Package foundation refinement — README and logo

**2026-11-30.** Established `README.Rmd` as the authoritative README source with `github_document` output and a generated-file notice. The generated `README.md` now describes the downstream-consumer purpose, development version, implemented `mrf_specification()` accessor, planned JSON v3 and DuckDB work, repository, and existing website without claiming unavailable functionality or a CRAN release. It includes badges for the existing R CMD check and pkgdown workflows and the Apache 2.0 license. CRAN badges were omitted because the package is unreleased; a Codecov badge was deferred because current external coverage reporting could not be confirmed.

Created an independently drawn transparent 480 × 554 PNG placeholder at `man/figures/logo.png` using base R's Quartz graphics device. Its simple navy-and-blue hex, document symbol, and `cmsmrf` text use the existing site palette without CMS branding. The README references this one asset, and pkgdown discovers it through the conventional package-logo location; no duplicate logo or pkgdown configuration change was needed. Added `README.Rmd` to `.Rbuildignore`. Updated `AGENTS.md` with source-only README editing and proportionate, time-limited verification conventions. No runtime dependency, functional code, development-plan status, or package version changed.

The requested `usethis::build_readme()` does not exist in installed `usethis` 3.2.2; current official usethis guidance identifies `devtools::build_readme()` as the standard renderer. That command was attempted but its `pak` subprocess could not create a cache lock outside the sandbox. The same `github_document` output was generated successfully with `rmarkdown::render()` and the installed Pandoc binary; the generated README notice, content, badges, and logo path were inspected. Pandoc warned that badge images could not be fetched because DNS was unavailable. The enduring instruction names the actual standard `devtools::build_readme()` command for normal development environments.

Visual inspection and file identification confirmed the logo's format and legibility. A local pkgdown attempt discovered the logo and began favicon generation but could not reach `realfavicongenerator.net`; complete local site rendering and live badge retrieval therefore remain unverified in this environment. `R CMD build` passed, including `README.md` and the logo while excluding `README.Rmd`, `AGENTS.md`, and `dev/`. Badge destinations match local workflow filenames and the license file. The existing `mrf_specification()` implementation and tests were not changed. Full package checks and tests were intentionally not repeated for this documentation and visual refinement. Temporary render artifacts were removed; no Stage 1 completion summary was added.
