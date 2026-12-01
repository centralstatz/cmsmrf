# cmsmrf v0.0.1 Development Plan

- Target package version: 0.0.1
- Current package development version: 0.0.0.9000
- Plan status: **Approved**
- Created: 2026-11-29
- Approved: 2026-11-29
- Last updated: 2026-11-30
- Governing architecture: [dev/architecture.md](architecture.md)
- Architecture status: **Approved**
- Target specification family: CMS Hospital Price Transparency (HPT)
- Target physical input format: JSON only

## Purpose and current state

This is the approved living roadmap for realizing the [v0.0.1 architecture](architecture.md). That document governs product scope and technical commitments; this plan sets the sequence of development and tracks intended work and its status. The [development record](development-record.md) captures realized work, decisions, findings, and verification. The [CMS specification ecosystem assessment](assessments/20261127-cms-specification-ecosystem.md) and [HPT structure assessment](assessments/20261127-hpt-specification-structure.md) provide the completed evidence base. The assessments are point-in-time records; the architecture, plan, and development record are maintained in place.

The R package foundation, development instructions, assessments, initial release scope, and target architecture are established. The package remains at `0.0.0.9000`. Stage 1 has completed the static specification reference, the complete 16-relation logical contract, and two representative fictional examples with focused internal fixtures. The model is authoritative in the package's `data-model` vignette, with a concise R help entry point and shared diagram. Inspection, extraction, a persistent database, and the complete user workflow described by the architecture remain to be implemented. The completed prerequisites are not future implementation stages.

The approved stages below cover the complete anticipated path through implementation, release readiness, CRAN and GitHub publication, and the return to development. Stages 1 and 2 are **Complete** after their respective verification. Stage 2 confirmed the internal processing direction; Stage 3 is the next stage and remains high level and **Pending**. Stages 4–7 also remain **Pending**. A stage becomes **Complete** only after its stage-level criteria have been verified. Record consequential open issues in the current stage or update its scope; do not use status as a substitute for evidence.

## Progressive development workflow

1. Elaborate only the next pending stage into proposed implementation increments, then collaboratively review and approve that detailed stage plan. Stages 1 and 2 have completed this planning step.
2. Undertake approved increments sequentially. Verify realized work, resolve consequential findings, and add dated entries to the development record as implementation and follow-up iterations occur.
3. Update this plan's increment and stage statuses from actual verification evidence; retain the detailed findings and rationale in the development record.
4. Verify the stage as a whole against its completion criteria and record its realized outcomes and consequential findings in a stage-level development record summary.
5. Only after that stage is complete and verified, elaborate the next stage. Repeat through integrated release verification, separately authorized release execution, and the post-release development transition.

The overall trajectory is planned upfront; detailed work is planned progressively from actual model decisions, selected technologies, interfaces, performance evidence, and limitations. Future stage increments are intentionally absent. Update stage descriptions, dependencies, or the remaining sequence when findings justify it. Identify consequential changes to the approved architecture, release scope, or development direction for collaborative review before adopting them. Keep this document a current roadmap rather than a detailed activity log; Git preserves its history.

The high-level plan and detailed Stage 1 and Stage 2 plans are approved. Detailed-plan approval does not authorize implementing all increments at once; each increment requires its own authorization. No plan approval authorizes CRAN submission, Git commits or pushes, tagging, or GitHub publication. Later stages need their own detailed plans and reviews; Stage 7 also needs authorization for externally visible release actions when reached.

## Version lifecycle

| Lifecycle state | Package version |
| --- | --- |
| Initial package development (current) | `0.0.0.9000` |
| Initial CRAN and matching GitHub release (target) | `0.0.1` |
| Development after that release | `0.0.1.9000` |

The release tag and GitHub release must identify the actual CRAN-accepted `0.0.1` source, while the later development commit advances `DESCRIPTION` to `0.0.1.9000` without altering that tag. The neighboring `readmit` package's `dev/release-procedure.md` supplies the established lifecycle convention: verify a development candidate; prepare and check the exact release-version source; submit and confirm it with CRAN; address actual review feedback; publish the matching GitHub tag and release only after acceptance; then derive and commit the next development version. Its release-specific commands, version increments, and package materials are not automatically applicable to `cmsmrf`.

## Approved stages

### Stage 1 — Specification reference, relational contract, and representative sources

- **Objective:** Establish the specification basis and a sufficiently precise, source-faithful model before processing choices are evaluated.
- **Scope:** Define the package-maintained static CMS HPT JSON v3 reference and programmatic access to it. Develop and document the detailed relational contract from the selected schema and dictionary: relation grains; source fields, types, meanings, and missingness; primary and foreign keys; file-scoped, source-relative integer identifiers; optional relations; metadata and diagnostic structures; and pricing interpretation. Author small, fictional, specification-conforming JSON examples and internal fixtures for representative nesting, repeated records, and irregular inputs. Verify the examples against the selected CMS reference without creating a compliance engine.
- **Dependencies:** Approved architecture and completed assessments.
- **Expected deliverables:** A documented and testable reference definition; the detailed model contract; independently authored bundled example sources and distinct internal fixtures suitable for later extraction work.
- **Completion criteria:** The reference identity and provenance agree with the approved architecture; the documented model covers relevant v3 source relationships without invented real-world identities, specifies the same structure for one or many source files (including empty optional relations), and is checked against the selected CMS artifacts; the examples are demonstrably conforming and usable as representative sources. Processing-specific adjustments, if evidence requires them, remain possible in later stages and must be reflected in the contract.
- **Status:** Complete — 2026-11-30; see the [Stage 1 completion summary](development-record.md#stage-1-completion-summary--2026-11-30) for integrated evidence and the feasibility handoff.
- **Detailed implementation plan:** Approved 2026-11-30. Increments 1.1–1.5 are complete.

#### Increment 1.1 — Establish the static CMS reference

- **Objective:** Give the model, examples, tests, and users one traceable statement of the approved CMS HPT JSON v3 development reference.
- **Scope and implementation requirements:** Establish one simple package-maintained definition containing the HPT family, JSON format, schema `3.0.0`, dictionary `3.0`, reference date `2026-11-27`, CMS source organization, repository commit `6855f04377ec6e87f88798cd618a27a826eebd2a`, and pinned artifact links. Provide a small public function returning ordinary R data, with its exact name and return shape decided during this increment rather than fixed by this plan. Document the function conventionally and keep the definition, help, and tests consistent. Do not bundle CMS artifacts or fetch them at runtime.
- **Dependencies and prerequisites:** Approved architecture and completed specification assessments.
- **Expected deliverables:** Package reference definition, documented public accessor, and focused reference-consistency tests.
- **Verification and completion criteria:** Compare every exposed reference element and its documentation with the approved architecture and pinned CMS source identity; execute the accessor and focused tests. The reference is reproducible without a runtime network request, and no version registry or specification download mechanism has been introduced. Record actual implementation and verification in the development record before marking the increment complete.
- **Status:** Complete — 2026-11-30; see the [development record](development-record.md#increment-11--establish-the-static-cms-reference) for realized work and verification.

#### Increment 1.2 — Define the source-derived relational contract

- **Objective:** Make the JSON v3 disclosures and explicit relationships precise enough to guide extraction feasibility without inventing real-world entities.
- **Scope and implementation requirements:** Derive the source relations from the selected CMS schema and dictionary. Define their purpose, grain, source-path basis, fields, types, meanings, missingness, repeated and optional structures, pricing forms, hospital context, modifiers, and explicit references. Specify separate, compact, file-scoped integer keys and source-relative positions, with primary and foreign key relationships. Define the same logical relations, columns, types, keys, and relationships for one or many input files, including required file identifiers and typed empty optional relations. Develop the source-derived portion of conventional package model documentation alongside these decisions.
- **Dependencies and prerequisites:** Increment 1.1 reference; approved architecture and specification assessments.
- **Expected deliverables:** An authoritative package `data-model` vignette for the source-derived relational contract, with traceable CMS field mappings and package-defined modeling decisions; a concise native R help entry point.
- **Verification and completion criteria:** Review relation coverage and each consequential mapping against the pinned schema and dictionary, including repeated records, distinct pricing representations, modifier links, and optional context. Check key paths, grains, and input-count invariance for consistency; identify any unsupported or ambiguous source relationship explicitly. The documentation is accessible without parsing an external MRF. Record verified decisions and remaining questions in the development record.
- **Status:** Complete — 2026-11-30; see the [development record](development-record.md#increment-12--define-the-source-derived-relational-contract) for realized work and verification.

#### Increment 1.3 — Complete the model with processing information

- **Objective:** Define how a completed database will explain its provenance, per-file outcomes, and consequential findings.
- **Scope and implementation requirements:** Extend the authoritative `data-model` vignette with package-generated creation and specification metadata, attempted source-file inventory, provenance, statuses, counts and summaries, and a diagnostic relation linked to files and, where possible, source paths or records. Distinguish these from CMS source fields and document their intended meanings, grains, keys, and missingness. Reconcile the complete model documentation across source-derived and generated relations, including pricing interpretation and limitations. After the complete model is defined, prepare one maintained high-level diagram for reuse in the vignette and README. Leave processing mechanics and diagnostic collection for later stages.
- **Dependencies and prerequisites:** Increment 1.2 source-derived contract and its file-scoped identity scheme.
- **Expected deliverables:** A unified authoritative model vignette covering source data, processing metadata, summaries, and diagnostics, with a reusable high-level diagram and a concise R help entry point.
- **Verification and completion criteria:** Review the complete contract for consistent relation grains, field types, keys, cross-references, optional and empty relations, and one-file/multiple-file structural invariance. Confirm that every attempted file can have an outcome and consequential findings can be traced to suitable source context, without presenting an empty diagnostic relation as compliance certification. Record justified open details for feasibility and extraction stages.
- **Status:** Complete — 2026-11-30; see the [development record](development-record.md#increment-13--complete-the-model-with-processing-information) for realized work and verification.

#### Increment 1.4 — Author representative examples and internal fixtures

- **Objective:** Supply readable, conforming examples for users and representative sources for the next stage's feasibility work.
- **Scope and implementation requirements:** Author a small set of fictional HPT JSON v3 MRFs independently of CMS's example files, progressing from a manually understandable source to richer nested and repeated structures. Cover relevant hospital metadata, multiple codes, charges, payer terms, distinct pricing forms, optional information, and modifiers where useful. Keep user-facing examples distinct from a proportionate set of internal fixtures for unusual, missing, malformed, unsupported-version, or ambiguous cases; defer exhaustive failure fixtures until the related processing behavior is designed. Make examples available as ordinary package files for later user access and extraction. Do not ship a prebuilt example database.
- **Dependencies and prerequisites:** Increment 1.3 complete model contract and its identified representative cases.
- **Expected deliverables:** Small bundled, clearly fictional JSON examples; focused internal fixtures; and evidence of example conformance to the selected CMS reference.
- **Verification and completion criteria:** Validate authored examples against the pinned CMS JSON schema using an appropriate existing development mechanism, and review dictionary conditions the schema does not fully express. Confirm that the examples exercise the intended model relationships, remain manually inspectable, contain no real hospital or payer data, and can support later source-to-relation reconciliation. Inspect internal fixtures for their intended distinct conditions. Record the validation method, actual results, and limitations in the development record.
- **Status:** Complete — 2026-11-30; see the [development record](development-record.md#increment-14--author-representative-examples-and-internal-fixtures) for realized work and verification.

#### Increment 1.5 — Verify Stage 1 and prepare the feasibility handoff

- **Objective:** Establish that the reference, complete model contract, examples, and fixtures jointly provide a reliable basis for Stage 2.
- **Scope and implementation requirements:** Reconcile the reference function and help, source and processing model documentation, example contents, fixtures, and verification findings. Resolve Stage 1 inconsistencies or record justified limitations. Identify representative model paths and remaining processing-specific uncertainties for later feasibility work without selecting or experimenting with a JSON processing mechanism. Update the development record with the realized stage findings and completion evidence, and update this plan's statuses only after verification.
- **Dependencies and prerequisites:** Increments 1.1–1.4 completed and individually verified.
- **Expected deliverables:** A reviewed Stage 1 foundation, focused cross-artifact verification results, a stage-level development record summary, and a clear handoff for subsequent Stage 2 planning.
- **Verification and completion criteria:** Confirm the reference matches the approved CMS snapshot; the documented model covers relevant source and package-generated information, preserves pricing meaning and explicit relationships, and remains structurally invariant to source-file count; examples conform to the reference and fixtures cover representative conditions. Verify conventional package documentation and applicable package checks for the work actually introduced. Record the actual evidence, consequential decisions, limitations, and open feasibility questions before marking Stage 1 complete; do not elaborate Stage 2 here.
- **Status:** Complete — 2026-11-30; see the [development record](development-record.md#increment-15--verify-stage-1-and-prepare-the-feasibility-handoff) for realized review and verification.

Stage 1 establishes reference information, a documented model, and representative sources. JSON processing and DuckDB materialization choices, extraction, diagnostic collection, operational failure behavior, and the complete public workflow remain for later stages. The absence of their implementation is not a Stage 1 completion defect.

### Stage 2 — JSON processing and DuckDB materialization feasibility

- **Objective:** Resolve the main technical uncertainty before committing to broad extraction implementation.
- **Scope:** Evaluate candidate ways to process nested HPT JSON and materialize the Stage 1 model in DuckDB, including DuckDB JSON facilities, incremental reading, batched writes, internal Parquet, or combinations where warranted. Use representative structures and realistically large sources without committing large MRFs. Compare source-order and relationship fidelity, diagnostic collection, memory, speed, temporary disk, dependency burden, complexity, and maintainability. Reconcile any findings that affect the detailed model before implementation proceeds.
- **Dependencies:** Stage 1 model and representative sources provide a meaningful extraction target.
- **Expected deliverables:** A documented, evidence-based processing and materialization approach, its measured constraints, and any justified model refinements or dependency decisions.
- **Completion criteria:** The selected approach has demonstrated correct representative extraction and a credible path for realistically large files with reasonable resource use; material limitations and tradeoffs are explicit; the model contract remains consistent with the approved architecture. A consequential architectural departure is raised for review rather than silently incorporated.
- **Status:** Complete — 2026-11-30; see the [Stage 2 completion summary](development-record.md#stage-2-completion-summary--2026-11-30) and [feasibility assessment](assessments/20261130-hpt-processing-feasibility.md).
- **Detailed implementation plan:** Approved 2026-11-30. Increments 2.1 and 2.2 are complete.

The confirmed internal direction is R/DBI orchestration, DuckDB native JSON reads with explicit nested field projections, SQL expansion at source grains, and direct file-backed DuckDB materialization. DBI and DuckDB are justified core runtime dependencies for later implementation. The [feasibility assessment](assessments/20261130-hpt-processing-feasibility.md) records the representative and realistic-source evidence, a whole-root memory limit and its native-reader remedy, and the Stage 3 handoff. Temporary structures remain internal and conditional; no external intermediate or additional parser was needed.

#### Increment 2.1 — Establish the processing architecture

- **Objective:** Turn the preferred DuckDB-centered direction into a concrete, reviewable internal design and identify the few questions that require practical confirmation.
- **Scope and implementation requirements:** Review relevant current DuckDB JSON, SQL, persistence, and R/DBI capabilities against the Stage 1 contract. Describe the intended flow from a single-root HPT JSON input through nested service, code, charge, payer, drug, modifier, and root-context values to persistent relations. Assign R coordination of paths, connections, file provenance, progress, and outcomes, with DuckDB retaining large source values and SQL transforming them where feasible. Account for input-order `file_id`, one-based source positions, parent-child keys, paired root arrays, optional and dictionary-defined attributes, and distinct price forms. Identify any useful connection-local temporary relations at natural source grains without presuming a second database, external files, or a general ingestion abstraction. Note the logical-to-physical type questions and the narrow ingestion, position, and materialization uncertainties to confirm in Increment 2.2. Small targeted probes may resolve a consequential documentation gap, but do not build a parallel extractor or implement the full 16-relation model. Treat DBI and DuckDB as anticipated dependencies; assess any SHA-256 or other support dependency only for a demonstrated need.
- **Dependencies and prerequisites:** Completed Stage 1 model, examples, fixtures, and handoff; approved detailed Stage 2 plan and separate authorization for this increment.
- **Expected deliverables:** A documented proposed internal processing flow, responsibility split, tentative intermediate grains and SQL transformation path, explicit assumptions and technical questions for confirmation, and a focused dependency rationale. Retain small experimental logic only if it can usefully inform or be adapted into Stage 3.
- **Verification and completion criteria:** Review the proposed flow against the documented model and the two bundled examples, tracing representative root, nested, optional, and repeated paths to their intended relations and positional keys. Confirm that the design keeps large source data inside the processing engine where practical and leaves temporary mechanisms internal. Document what current technical evidence establishes and what still needs measurement; do not claim large-file feasibility from documentation or small examples alone.
- **Status:** Complete — 2026-11-30; see the [technical assessment](assessments/20261130-hpt-processing-architecture.md) and [development record](development-record.md#increment-21--establish-the-processing-architecture). The direction remains proposed until practical feasibility confirmation.

#### Increment 2.2 — Confirm practical feasibility and finalize the architecture

- **Objective:** Establish with proportionate evidence whether the proposed architecture can support representative source-faithful extraction and realistically large HPT JSON files.
- **Scope and implementation requirements:** Start with the preferred native DuckDB ingestion and SQL transformation path. Use the bundled basic and detailed files to exercise representative nested levels, source positions, repeated records, optional content, and dollar, percentage, and algorithm terms; compare selected materialized counts and relationships with the known Stage 1 expectations. Test ingestion and representative transformation on a modest selection of realistically large public HPT JSON files kept outside the package repository, recording source identity and size. Measure practical elapsed time, peak memory, and temporary and persistent disk use where observable, with no arbitrary pass threshold or exhaustive benchmark suite. Reopen a representative persisted DuckDB result independently to confirm the storage route. A small adaptable prototype is sufficient; complete field coverage, processing metadata, diagnostics, public APIs, and full failure policy remain for later stages. If native ingestion has a meaningful limitation, investigate only the narrowest viable alternative way to feed DuckDB, such as incremental reading or batched ingestion, while retaining SQL transformation and the same persistent output; consider external intermediates only on evidence of benefit. Document dependency and maintainability consequences, any justified model refinement, and the realized architecture for Stage 3.
- **Dependencies and prerequisites:** Completed and reviewed Increment 2.1 direction and its identified confirmation questions; separate authorization for this increment.
- **Expected deliverables:** Focused representative extraction evidence, observed resource characteristics and limits for realistic sources, a confirmed or evidence-refined internal architecture, justified dependency decisions, and an implementation handoff for later Stage 3 planning. Any reusable experimental code may be retained in `dev/` without becoming a second production implementation.
- **Verification and completion criteria:** Show that representative source positions, parent-child relationships, and distinct price forms can be preserved through the proposed flow, and that persistent DuckDB relations can be reopened and queried after the producing connection closes. Establish a credible route for very large single-root files with reasonable observed resource use, or document a consequential limit and investigate a focused remedy before claiming Stage 2 complete. Compare only the representative records and counts needed for the architectural decision; record measurement conditions, limitations, and tradeoffs. Reconcile the resulting decision with the approved relational contract and architecture, and raise any consequential departure for collaborative review. Do not require a complete extractor or compliance validation to establish feasibility.
- **Status:** Complete — 2026-11-30; see the [feasibility assessment](assessments/20261130-hpt-processing-feasibility.md) and [development record](development-record.md#increment-22--confirm-practical-feasibility-and-finalize-the-architecture).

### Stage 3 — End-to-end inspection and persistent extraction foundation

- **Objective:** Establish a working path from supported JSON source files to an independently queryable DuckDB database.
- **Scope:** Implement useful source inspection and a core source-aware extraction path using the chosen processing approach. Create the defined database structure for both single-file and multiple-file operations, including empty optional relations, file identifiers, core source relations, processing metadata, per-file outcomes, and a diagnostic recording path. Preserve source positions and explicit relationships. Collect inspection facts during extraction where practical, and provide basic, suppressible processing feedback.
- **Dependencies:** Stage 2 approach and the current detailed model contract.
- **Expected deliverables:** Working inspection and database creation capabilities for representative sources; a persistent database that can be reopened with ordinary DuckDB and DBI tools; focused tests of keys, relationships, input-count invariance, and baseline processing outcomes.
- **Completion criteria:** Representative single-file and multiple-file inputs produce the same defined tables, columns, keys, and relationships; generated databases remain queryable after the R session and source context are gone; core source records, file outcomes, and reported findings are traceable; tests establish this end-to-end behavior. Remaining field coverage and failure policies are explicit for Stage 4.
- **Status:** Pending.

### Stage 4 — Complete fidelity, diagnostics, and operational behavior

- **Objective:** Complete the approved extraction scope and make processing outcomes trustworthy under varied source conditions.
- **Scope:** Cover the remaining v3 source fields, repeated and optional structures, modifier and other file context, and distinct pricing representations without changing their meaning. Complete database-resident provenance, inventories, counts, summaries, and consequential diagnostics. Establish behavior for unsupported versions, unexpected or unknown content, malformed or partly usable files, multi-file failures, transactions, and partial success. Refine readable, suppressible feedback and processing efficiency. Test realistic resource use and document practical limits.
- **Dependencies:** Verified Stage 3 database path and established processing approach.
- **Expected deliverables:** Source-faithful extraction across the approved JSON v3 model; robust database and file-level outcome semantics; meaningful diagnostics and feedback; tests of fidelity, failure handling, and realistic resource use.
- **Completion criteria:** Relevant source information and relationships are preserved or consequential omissions are reported; failed sources cannot appear complete; each attempted file has an interpretable outcome; database metadata and diagnostics remain useful after the session ends. Tests cover repeated records, pricing forms, missing and optional data, empty relations, source isolation, ambiguous links, and failure cases; measured resource behavior and limitations are recorded.
- **Status:** Pending.

### Stage 5 — Public workflow, documentation, and package integration

- **Objective:** Make the implemented capabilities understandable and usable as a coherent R package.
- **Scope:** Finalize a minimal public interface for the specification reference, bundled example access, source inspection, parsing to DuckDB, and processing outcomes. Document functions, the relational model, pricing distinctions and limitations, metadata and diagnostics, and independent DuckDB/DBI access with grain-aware SQL examples. Show the ordinary workflow from readable fictional JSON through inspection and extraction to queries, using the same extraction path as external files. Align README, DESCRIPTION, and pkgdown with realized functionality, including reconciliation of the foundation's broad validation wording.
- **Dependencies:** Verified Stage 4 behavior and observed interface needs; documentation is also developed alongside earlier stages.
- **Expected deliverables:** Deliberate, documented public APIs; a usable example workflow and model guide; aligned package metadata and website content.
- **Completion criteria:** A new user can locate and inspect bundled sources, create and reopen an example DuckDB database through ordinary package operations, interpret its model and processing results, and reconcile selected source values with extracted records. Public documentation describes implemented behavior and limits accurately; examples and website presentation are coherent.
- **Status:** Pending.

### Stage 6 — Integrated verification and release readiness

- **Objective:** Establish that the complete development-version package meets the approved v0.0.1 architecture and is ready for release preparation and a separate authorization decision.
- **Scope:** Verify the full workflow, model invariance, reference consistency, examples, fidelity, diagnostics, failure semantics, persistence, documentation, dependency choices, installation, standard package checks, and pkgdown output. Recheck practical performance and resource limits on representative and realistically large files. Review CRAN-oriented package requirements, metadata, release-facing documentation, and applicable check findings. Resolve release-blocking findings and reconcile remaining documentation or scope discrepancies while retaining the development version; exact release-version preparation and checks belong to Stage 7.
- **Dependencies:** All earlier stages complete and verified.
- **Expected deliverables:** An integrated verification record, resolved release-blocking issues or explicitly accepted limitations, and a reviewed development-version candidate for Stage 7.
- **Completion criteria:** Evidence shows the implemented package satisfies the approved initial release scope, builds, installs, loads, and passes applicable R package checks; documentation and website reflect the package; dependencies, CRAN-oriented requirements, and limitations have been reviewed. The verified candidate remains at `0.0.0.9000`. Its readiness does not itself authorize a version change, CRAN submission, GitHub publication, or any other release action.
- **Status:** Pending.

### Stage 7 — Package release and post-release development transition

- **Objective:** Publish the verified initial package to CRAN, publish its matching GitHub release, and return the repository to development.
- **Scope:** Adapt the established `readmit` release procedure to the realized `cmsmrf` package when this stage is elaborated. With appropriate review and authorization, prepare and commit the `0.0.1` release-version source and notes, verify that exact source against applicable CRAN requirements, submit and confirm the CRAN submission, and address any review feedback with renewed verification and approval as needed. Confirm successful CRAN publication before creating the corresponding `v0.0.1` Git tag and GitHub release at the accepted source commit. Reconcile public release-status wording and the website where needed, then advance, review, commit, and synchronize the development repository at `0.0.1.9000` with consistent metadata and development notes.
- **Dependencies:** Stage 6 completed and its development-version candidate reviewed; Stage 7 detailed plan and consequential external actions separately approved. CRAN review and acceptance depend on an external process with no presumed timeline.
- **Expected deliverables:** A package-specific release procedure established when this stage is elaborated; a verified and CRAN-published `0.0.1` package; matching `v0.0.1` Git tag and GitHub release; accurate public release status; and a synchronized `0.0.1.9000` development state. Any temporary submission record is resolved according to the established procedure.
- **Completion criteria:** CRAN has published the accepted `0.0.1` source; the GitHub release and tag identify that same version and source commit, after acceptance; the intended public documentation and website state are verified; and the post-release version, notes, commit, and synchronization are complete. Submission or email confirmation alone does not satisfy this stage. If CRAN requires a different accepted version, revisit the target and post-release versions through collaborative review before treating the stage as complete.
- **Status:** Pending.

## Scope and open decisions

The roadmap covers the approved JSON v3 reference, model, inspection, source-aware extraction, one persistent DuckDB output, database-resident summaries and diagnostics, bundled examples, public workflow, documentation, integrated verification, and the complete initial release lifecycle. Tests and documentation begin with their relevant capabilities and culminate in integrated review. The output model remains invariant to source-file count. SQL and ordinary R tools provide initial exploration; no specialized analytical exploration interface is planned.

Stage 2 established the internal processing mechanism and justified DBI and DuckDB as core runtime dependencies without changing the logical model. Full physical database types and constraints, public processing function names and signatures, transaction policy, unknown-field and version-mismatch behavior, diagnostic collection criteria, hashing mechanism and cost, and resource limits beyond the tested sources remain for appropriate implementation stages. Later stages should use observed results rather than speculative framework layers.

The exact `cmsmrf` release procedure, CRAN submission and review response, release-candidate identity, and any needed website or metadata updates depend on the completed package and applicable requirements when Stage 7 begins. The `readmit` convention normally advances a rejected submission to a patch version; because this plan explicitly targets publication of `0.0.1`, any CRAN-driven version change would require collaborative review rather than a silent change to this roadmap. No next-release scope is established by the `0.0.1.9000` transition.

CSV tall/wide, Transparency in Coverage, other CMS families, broad historical versions, runtime specification syncing, MRF discovery and downloading, compliance certification, operational warehousing, alternate public database formats, generic adapters, real-world identity resolution, price normalization and benchmarking, economic modeling, dashboards, and dedicated analytical exploration functions are outside v0.0.1. These deferred possibilities do not add work to the present roadmap.
