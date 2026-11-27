# Agent Instructions

## 1. Package purpose and scope

`cmsmrf` is an R package for understanding, exploring, inspecting,
validating, and parsing healthcare price transparency machine-readable
files (MRFs) specified by the Centers for Medicare & Medicaid Services
(CMS).

The package provides a programmatic bridge between what CMS specifies
and what healthcare entities disclose. Its purpose is to make CMS
specifications and their published implementations accessible,
understandable, and usable within the R ecosystem while preserving their
underlying information, structures, relationships, requirements, and
limitations.

The permanent package scope encompasses CMS healthcare price
transparency MRF specifications, including Hospital Price Transparency
(HPT), Transparency in Coverage (TiC), and additional specification
families that CMS may introduce in the future.

The permanent package scope must be distinguished from the approved
implementation scope of a particular release. Do not implement
functionality outside the currently approved scope.

The package provides reusable infrastructure for working with CMS
specifications and MRFs. Downstream healthcare pricing analysis,
economic interpretation, cost modeling, decision-support applications,
and organization-specific operational ingestion workflows are outside
its scope.

## 2. Architectural principles

### Specification-first development

Authoritative CMS specifications are the basis for package
functionality. Derive expected structures, field definitions,
requirements, validation rules, and relational data models from
applicable CMS specifications rather than inferring them from individual
published MRFs.

Distinguish between:

- Original authoritative CMS specification artifacts.
- Package-defined programmatic representations of those specifications.
- Package-defined relational models derived from those specifications.
- Published MRF implementations of those specifications.

Define expected structures independently of observed implementations so
that published files can be assessed against those structures.

Make package-defined mappings, interpretations, and modeling decisions
explicit and traceable to their specification basis. Do not represent
package-defined decisions as CMS requirements when they are not.

### Source fidelity

Preserve disclosed information and structural relationships faithfully.
Do not silently discard, repair, normalize, consolidate, or reinterpret
source information.

Communicate information loss, unsupported structures, nonconforming
values, and processing failures explicitly through appropriate
diagnostics. Distinguish source nonconformance from package limitations
and extraction failures.

Do not introduce downstream analytical assumptions into specification
representations or source-faithful relational models.

### Transparency and interpretability

Make relevant specification structures, definitions, requirements,
relationships, mappings, assumptions, limitations, and processing
diagnostics accessible to users.

Users should be able to investigate what CMS specifies, what a published
file contains, how the file conforms to the specification, and how its
information is represented by the package.

Distinguish technical specification conformance from legal or regulatory
compliance. Do not imply that successful package validation establishes
regulatory compliance.

### Separation of concerns

Maintain appropriate conceptual separation between specification
acquisition and management, specification representation and
exploration, relational model definition, file identification and
inspection, validation and diagnostics, parsing and extraction, and
output and storage.

Keep logical data models independent of particular storage technologies
where practical. Avoid coupling reusable package functionality to a
particular downstream application, healthcare organization, or
analytical workflow.

These principles establish conceptual boundaries, not a prescribed
implementation structure.

### Extensibility

Design the package so that additional CMS specification families,
versions, disclosure types, and file formats can be accommodated as
requirements evolve.

Do not implement speculative functionality or introduce elaborate
abstractions solely in anticipation of future requirements. Establish
abstractions in response to evidence and demonstrated needs.

### Reproducibility and provenance

Explicitly identify the applicable CMS specification and its version or
other authoritative revision identifier. Preserve relevant source
provenance and make processing decisions reproducible.

Distinguish specifications published by CMS, specifications recognized
by the package, and specifications supported by implemented package
functionality.

Do not silently change the interpretation of an existing MRF because a
newer specification becomes available. Make specification selection and
compatibility behavior explicit.

## 3. R package development standards

Follow the conventions and best practices described in [R Packages
(2e)](https://r-pkgs.org/) by Hadley Wickham and Jenny Bryan as the
primary general reference for R package development.

Follow applicable CRAN requirements and established R package
conventions throughout development, rather than addressing them only
before release.

Use established package development infrastructure, including roxygen2
for documentation, testthat for testing, pkgdown for the package
website, and automated package checks and code coverage workflows.

Design public interfaces deliberately. Favor consistent naming,
predictable behavior, clear documentation, informative errors and
warnings, and appropriate tests. Export functions intentionally rather
than exposing internal implementation details by default.

Maintain generated documentation and namespace configuration through
their established generation mechanisms.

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

For specification-related functionality, use authoritative specification
artifacts and appropriate test fixtures to assess correctness.
Distinguish specification conformance, extraction completeness, and
relational integrity where relevant.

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
