# Agent Instructions

## 1. Package purpose and scope

`cmsmrf` is an R package for downstream consumers who need to
understand, inspect, parse, and explore healthcare price transparency
machine-readable files (MRFs) published under Centers for Medicare &
Medicaid Services (CMS) requirements. Its intended users include
analysts, researchers, data scientists, and developers building
analytical workflows; it is not primarily a reporting-entity authoring
tool.

The specification drives the package, but interpretable and analyzable
data is the goal. Derive data structures and processing logic from
authoritative CMS reference specifications so published pricing
information becomes easier to access, understand, and analyze. Parsing
into source-faithful structured data is the central intended capability.
Inspection and exploration should help users recognize characteristics
and limitations that matter for downstream interpretation.

The permanent package scope encompasses CMS healthcare price
transparency MRF specifications, including Hospital Price Transparency
(HPT), Transparency in Coverage (TiC), and additional specification
families that CMS may introduce in the future.

The permanent package scope must be distinguished from the approved
implementation scope of a particular release. Do not implement
functionality outside the currently approved scope.

Prioritize analytical usability, source fidelity, interpretability,
transparency, reproducibility, maintainability, and simplicity. The
package may support broader pricing projects, but price benchmarking,
healthcare economic modeling, decision support, identity resolution,
operational MRF collection, and organization-specific workflows are
outside its scope.

## 2. Architectural principles

### Specification-first development

Authoritative CMS specifications are the basis for understanding
expected MRF information and for deriving package data structures and
processing logic. Do not infer expected structures solely from
individual published MRFs. Implement specification details insofar as
they help users understand, extract, preserve, or interpret published
information, or recognize issues affecting those activities; not every
regulatory or technical rule requires executable package functionality.

Distinguish between:

- Original authoritative CMS specification artifacts.
- Package-defined representations and relational models derived from
  relevant specifications.
- Published MRF implementations of those specifications.

Define expected structures independently of observed implementations so
that published files can be assessed where useful to downstream
consumption.

Make package-defined mappings, interpretations, and modeling decisions
explicit and traceable to their specification basis. Do not represent
package-defined decisions as CMS requirements when they are not.

Treat each supported CMS specification as the input structure assumed by
extraction: its layout, property names, array and object hierarchy, and
parent-child relationships guide direct parsing and reshaping. Do not
add an independent comprehensive validation pass, structural repair, or
alternative processing paths for fundamentally nonconforming files. If
an assumed structure cannot be processed, ordinary extraction failure
handling is generally sufficient. Unknown properties outside the
approved extraction model can ordinarily be ignored.

### Source fidelity

Preserve the distinctions, context, and relationships necessary to
understand and analyze disclosed information faithfully. A useful
structured representation may differ from the physical file layout. Do
not silently discard, repair, normalize, consolidate, or reinterpret
source information in ways that change its meaning.

Record consequential information loss, unresolved relationships,
conversion problems, and processing failures encountered during ordinary
extraction through lightweight diagnostics. Diagnostics are not an
exhaustive inventory of specification deviations. Distinguish package
limitations and extraction failures from observed source-value problems
without assigning a compliance score.

Prefer ordinary parsing and type conversion for expected source fields
over restrictive validation. Retain convertible numeric strings and
representable source text, even when values appear implausible or
violate a value-level CMS expectation. An unconvertible numeric value
should become `NULL` with a consequential finding while other usable
information survives; a missing optional value ordinarily becomes `NULL`
without a finding. Do not proactively check required fields,
enumerations, economic plausibility, or every missing or unexpected
value. A support gate that identifies a source’s format or declared
version is distinct from such validation. Reserve file-level failure for
an inability to perform or complete extraction; missing CMS-required
information alone is not a failure if transformation can proceed.

Do not introduce unsupported analytical assumptions into source-faithful
representations. In particular, do not equate a source record or
repeated billing code with a unique interchangeable real-world service,
treat missing values as zero, turn unlike pricing methodologies into
comparable dollar amounts without a defensible basis, or invent
relationships between records.

### Transparency and interpretability

Make relevant specification structures, meanings, relationships,
mappings, assumptions, limitations, and processing diagnostics
accessible to users in proportion to their analytical value.

Users should be able to investigate what a published file contains, how
its information is represented by the package, and which relevant
expectations are drawn from CMS specifications.

Distinguish processability, analytical usability, extraction integrity,
and legal or regulatory compliance. Successful extraction means the
implemented operation completed; it does not certify source conformance
or imply that every value was usable. Inspection and reactive
diagnostics should support downstream interpretation without a
compliance rules engine, diagnostic taxonomy, severity classifications,
or speculative extra source passes. Preserve useful information through
ordinary transformation and communicate consequential limitations
encountered in that work.

### Separation of concerns

Maintain appropriate conceptual separation between specification
reference, file inspection, parsing and extraction, source-faithful
representation, exploration, diagnostics, and output or storage.

Keep logical data models independent of particular storage technologies
where practical. Avoid coupling reusable package functionality to a
particular downstream application, healthcare organization, or
analytical workflow.

These principles establish conceptual boundaries, not a prescribed
implementation structure.

### Extensibility

Favor stable information concepts across formats and versions where the
evidence supports them, without forcing equivalence or committing to
comprehensive historical support. Adapt to new CMS requirements
deliberately when they materially affect the package’s purpose or
functionality.

Do not implement speculative functionality or introduce elaborate
abstractions solely in anticipation of future requirements. Establish
abstractions in response to evidence and demonstrated needs.

### Reproducibility and provenance

Establish an explicit CMS reference specification or snapshot for
development and document its version, source, and straightforward
revision provenance where useful. Derive relevant functionality and
tests from it; communicate the package’s supported scope. Reassess
material CMS changes and update the reference and package deliberately
when appropriate. Do not automatically adopt new specifications at
runtime or assume every change requires a package update.

Distinguish specifications published by CMS, specifications recognized
by the package, and specifications supported by implemented package
functionality.

Do not silently change the interpretation of an existing MRF because a
newer specification becomes available. Make compatibility behavior clear
and establish support for other versions through evidence and testing,
not an unconditional promise. Avoid specification registries, automatic
synchronization, artifact-level revision systems, and parallel engines
for every historical version unless a concrete analytical need warrants
them.

## 3. R package development standards

Follow the conventions and best practices described in [R Packages
(2e)](https://r-pkgs.org/) by Hadley Wickham and Jenny Bryan as the
primary general reference for R package development.

For the current behavior and configuration of a specific development
tool, consult that tool’s official documentation and maintained
templates. Use the neighboring `readmit` repository as a practical
example where relevant, not as authority over current guidance or this
package’s approved scope. Prefer standard package tooling; document and
justify a custom departure when a concrete package need requires one.

Follow applicable CRAN requirements and established R package
conventions throughout development, rather than addressing them only
before release.

The package’s intended functionality, usability, performance,
maintainability, and architecture take precedence over distribution
through any particular repository. Where appropriate, adapt the
verification environment to CRAN requirements rather than compromising
ordinary package behavior. CRAN submission is an optional distribution
decision, not a prerequisite for a package release. Evaluate future CRAN
requirements and actual reviewer feedback collaboratively in light of
their implications and the value of CRAN distribution. Reasonable
changes to address demonstrated defects, confirmed requirements, or
actual reviewer feedback remain appropriate.

Every completed package release should have a verified release-version
source, appropriate release notes, and a corresponding versioned GitHub
tag and release. Continue using CRAN-oriented package checks to inform
package quality and release readiness, regardless of whether submission
to CRAN is planned.

Use established package development infrastructure, including roxygen2
for documentation, testthat for testing, pkgdown for the package
website, and automated package checks and code coverage workflows.

Design public interfaces deliberately. Favor consistent naming,
predictable behavior, clear documentation, informative errors and
warnings, and appropriate tests. Export functions intentionally rather
than exposing internal implementation details by default.

Maintain generated documentation and namespace configuration through
their established generation mechanisms.

`README.Rmd` is the authoritative README source. Make all README content
changes there and regenerate the tracked `README.md` with
`devtools::build_readme()`; never edit the generated Markdown by hand.
Keep source and output consistent, and ensure README examples, badges,
and claims reflect implemented functionality, actual infrastructure, and
release status.

Follow the package versioning conventions described in R Packages (2e).
Use development versions ending in `.9000` as appropriate. Do not
advance to a release version until the approved release scope has been
implemented, verified, documented, and explicitly approved for release.

## 4. Dependency policy

Minimize unnecessary dependencies. Dependency discipline takes
precedence over stylistic preferences.

Prefer base R when it provides a clear, reliable, efficient, and
maintainable solution. Introduce dependencies when they provide
meaningful benefits in functionality, correctness, performance,
interoperability, or maintainability.

When evaluating dependencies, consider:

- The functionality required and the suitability of existing
  alternatives.
- Direct and transitive dependencies.
- Installation burden and platform compatibility.
- Runtime performance and resource requirements.
- Long-term maintenance and reliability.
- Whether the dependency supports core functionality or an optional
  capability.

Use `Imports`, `Suggests`, and other dependency declarations
appropriately. Handle unavailable optional dependencies explicitly and
provide informative guidance when optional functionality requires them.

Do not introduce dependencies solely for syntactic convenience,
stylistic consistency, or anticipated future functionality.

Document the rationale for consequential dependency decisions in the
relevant assessment or architecture documentation.

Dependency minimization does not justify unnecessary reinvention of
reliable, established software. The objective is to minimize overall
complexity and maintenance burden, not simply the number of declared
dependencies.

## 5. R coding conventions

Write clear, idiomatic, readable, and maintainable R code.

Tidyverse design principles, including consistency, composability, and
predictable interfaces, are encouraged where appropriate. Tidyverse
syntax and dependencies are not mandatory. Choose implementation
approaches according to the dependency policy and the requirements of
the task.

Prefer the native R pipe (`|>`) where piping improves readability and is
compatible with supported R versions.

Comment code throughout to communicate intent, explain non-obvious
logic, document assumptions, and clarify consequential implementation
decisions. Comments should complement readable code rather than
mechanically restate each operation.

Avoid unnecessary complexity, premature abstraction, and premature
optimization. Consider the memory and computational characteristics of
large MRFs when designing and evaluating relevant functionality.

## 6. Development process

### Evidence-driven development

Conduct relevant assessments before making consequential domain or
architectural decisions.

Use `dev/assessments/` for substantive investigations that establish
domain understanding and provide evidence for subsequent decisions.
Introduce this directory and its contents when the corresponding
assessment work is authorized.

Prioritize authoritative sources when investigating CMS specifications.
Record relevant source references, specification revisions, and other
information needed to reproduce or verify findings.

Distinguish documented facts, empirical observations, interpretations,
recommendations, and unresolved questions. Do not present assumptions as
established facts.

Assessments inform architecture; they do not constitute approval to
implement their recommendations.

### Assessment documents

Assessment documents record substantive investigations that establish
domain understanding, evaluate evidence, investigate technical
questions, or inform later project decisions. Their findings may inform
architecture, development planning, or dependency choices, but
recommendations are not approved implementation decisions.

Assessments are point-in-time records of the evidence, circumstances,
understanding, and conclusions available when conducted. Preserve
completed assessments rather than continually updating them as the
external environment changes. When material changes warrant renewed
investigation, write a new dated assessment and reference earlier work
where useful. Correct factual errors or other defects when necessary,
while making the correction apparent rather than silently replacing the
original point-in-time perspective.

Store every assessment in `dev/assessments/` with a concise,
descriptive, lowercase, hyphen-separated filename of the form
`YYYYMMDD-descriptive-name.md`. The date is the assessment date, not a
source’s publication date. Begin each document with a descriptive title
and, at minimum, the assessment date (`YYYY-MM-DD`), current package
development version, target package release where applicable, and scope.

Organize each assessment to explain its objective, scope and boundaries,
research approach, findings and evidence, implications for `cmsmrf`,
unresolved questions and limitations, and sources. Adapt the
organization to the subject instead of imposing a rigid template.
Prioritize authoritative primary sources and give direct, traceable
references. Record artifact versions, publication or revision dates,
retrieval dates, and other provenance where relevant. Distinguish
documented facts, empirical observations, interpretations, hypotheses,
and recommendations; state uncertainty, conflicting evidence, access
limitations, and information that could not be independently verified.

Keep assessments distinct from living project documentation. The current
approved architecture and development plan belong in their living
documents, which are updated in place and retain history through Git. Do
not create redundant historical copies of those documents in
`dev/assessments/`.

### Architecture and planning

Establish and obtain approval of the target architecture before
substantive functional implementation.

Maintain the current target architecture in `dev/architecture.md` and
the current development plan in `dev/development-plan.md` once those
documents have been authorized and established.

The architecture should define the approved release scope, intended
capabilities, structural decisions, boundaries, and relevant technical
rationale. The development plan should organize implementation into
stages and communicate current progress.

Do not independently expand the approved scope or make consequential
departures from the approved architecture. Raise such decisions for
review.

### Progressive implementation

Follow a progressive development process:

1.  Establish the package development foundation.
2.  Conduct relevant assessments.
3.  Establish and approve the target architecture.
4.  Establish a high-level development plan.
5.  Progressively detail and implement development stages.
6.  Verify each stage before detailing the next stage.
7.  Complete release verification and obtain approval before releasing.

Keep future stages high-level until preceding stages have been completed
and verified. Do not invent detailed future increments or treat
intentionally unspecified future implementation details as planning
deficiencies.

Work within the currently authorized task or development increment. Do
not automatically proceed to subsequent work simply because the current
task has been completed.

Introduce directories, files, dependencies, and infrastructure as they
become necessary. Do not create speculative scaffolding solely in
anticipation of future implementation.

## 7. Documentation and Git history

Git is the mechanism for tracking the historical evolution of the
project.

Maintain architecture, development planning, and other living
documentation as current representations of their intended subject
matter. Update existing documents as their subject matter evolves rather
than creating redundant historical copies solely to preserve prior
versions.

For example, `dev/architecture.md` should describe the current approved
target architecture. When a subsequent release changes that target,
update the existing document; Git retains its history.

Assessment documents may remain as substantive records of distinct
investigations and their findings. Do not confuse these records with
living architecture or planning documentation.

Keep user-facing documentation consistent with implemented
functionality. Distinguish intended capabilities from available
capabilities and do not document nonexistent functionality as
operational.

Keep development-only materials out of distributed package builds where
appropriate. Do not commit large source MRFs, generated data artifacts,
credentials, or secrets without explicit authorization and an
appropriate repository strategy.

Inspect the working tree before making changes. Preserve unrelated user
work and do not rewrite Git history or remove potentially valuable
uncommitted work without explicit authorization.

Do not commit, push, tag, or publish releases unless explicitly
instructed.

## 8. Verification and reporting

Verify changes using appropriate tests, package checks, documentation
checks, and other relevant validation mechanisms.

Keep verification meaningful and proportionate to the scope and risk of
the change. During implementation increments, prioritize focused checks
of changed functionality, relevant tests, documentation, and completion
criteria. Run broader package checks when the change warrants them and
during integrated stage and release verification; do not mechanically
repeat expensive or unrelated checks for every small change. Use
reasonable command and external-operation time limits, distinguish
package defects from environment limitations, and avoid repeated retries
of stalled or unrelated environmental work. Report actual results,
including failures, skipped checks, limitations, and their implications.

Distinguish demonstrated software defects and confirmed requirements
from potential risks, unresolved questions, and speculative concerns. A
potential concern alone does not establish a release blocker or justify
corrective implementation. Match development and verification effort to
the evidence, possible consequences, and current increment.
Release-readiness review establishes reasonable preparation for the
intended distribution, not guaranteed first-attempt CRAN acceptance. If
CRAN submission is pursued, use its submission and reviewer-feedback
process to address concrete findings rather than trying to anticipate
every objection.

For specification-related functionality, use authoritative specification
artifacts and appropriate test fixtures to assess correctness.
Distinguish processing success, specification-informed structural
issues, extraction completeness, relational integrity, and analytical
limitations where relevant.

Test meaningful behavior, including relevant edge cases and failure
conditions. Do not introduce artificial functionality or meaningless
tests solely to improve coverage statistics or check results.

Do not suppress legitimate check findings or conceal unsupported
behavior. Report limitations and unresolved issues explicitly.

Do not claim that a test, check, workflow, deployment, or implementation
succeeded unless it has actually been executed and verified. Distinguish
local verification from remote workflow execution and external service
configuration.

At the completion of each task, report as applicable:

- Changes made.
- Verification performed and actual results.
- Errors, warnings, notes, skipped checks, and environmental
  limitations.
- Unresolved issues and outstanding requirements.
- Consequential decisions made without explicit direction and their
  rationale.
- Deviations from approved requirements or architecture.
- Current Git status.

Stop at the boundary of the authorized task and await further direction.
