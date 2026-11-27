# CMS Hospital Price Transparency Specification Ecosystem

- Assessment date: 2026-11-27
- Package development version: 0.0.0.9000
- Target release: 0.0.1
- Scope: CMS Hospital Price Transparency (HPT) machine-readable file (MRF) specification lifecycle, publication, versions, applicability, and historical access
- Evidence retrieved: 2026-11-27, unless a source date is stated separately

This is a point-in-time investigation, not an approved package architecture or a determination of legal compliance. “CMS states” identifies a documented CMS position; “observed” identifies a direct examination of published artifacts or Git history; “interpretation” identifies a conclusion drawn from that evidence.

## Executive summary

CMS establishes HPT disclosure obligations through regulation at 45 CFR Part 180. Since July 1, 2024, the rule has required an MRF to conform to a CMS template layout, data specifications, and data dictionary. CMS points hospitals from its [HPT resources page][cms-resources] to the [CMSgov HPT repository][repo], which contains the CSV dictionaries and tall/wide templates, the JSON dictionary and schema, examples, and update guidance. The [online validator][tool] is a separate operational aid; CMS explicitly cautions that passing its form-and-manner checks does not certify compliance with all HPT requirements. [2024 final rule][rule24], [CMS webinar][webinar26].

**Observed:** The HPT repository identifies versions in filenames and documents, but had **no Git tags or GitHub releases** on the assessment date. Its `master` branch, commits, and archived directories provide history; a version label alone does not identify a unique full collection of artifacts. In November 2026, CMS moved the MRF materials into `Machine-readable file/`, changing branch-based paths without changing the v3 schema bytes. [Repository reorganization][commit-reorg], [GitHub tags endpoint][api-tags], [GitHub releases endpoint][api-releases].

**CMS states:** The v3.0 dictionaries and V3.0.0 schema/templates correspond to requirements effective January 1, 2026, with CMS enforcement of the new and revised § 180.50 provisions beginning April 1, 2026. Earlier v2 materials remain in the repository archive. The CY 2027 HPT request for information seeks feedback; this investigation found no published successor HPT MRF specification or fixed next implementation date. [2026 final rule][rule26], [CMS HPT overview][cms-main], [current JSON schema guidance][json-schema-guide].

**Interpretation for later design:** Discovery must consider regulation, the CMS HPT page, repository changes, and guidance together. Reproducible references should identify both a CMS version label **and** the exact artifact revision and applicability context. These are assessment implications, not decisions to bundle, retrieve, register, or represent specifications in any particular way.

## Objective, boundaries, and method

The investigation asks: if CMS changed the hospital MRF specification tomorrow, where would an external maintainer discover and obtain it, what would identify the changed artifacts, when would it apply, and what would need review before adapting `cmsmrf`? It examines official CMS pages, two HPT final rules and supporting guidance, the CMSgov HPT repository and its actual Git history, repository discussions, and the official validator. It does not assess individual data fields exhaustively, collect hospital files, decide `cmsmrf` architecture, or assess Transparency in Coverage (TiC) beyond distinguishing that separate CMS program.

I read the current CMS sources and made a temporary **read-only research clone** of `CMSgov/hospital-price-transparency` outside this repository. At assessment time its default branch was `master`, HEAD was `6855f04377ec6e87f88798cd618a27a826eebd2a` (2026-11-24), and its reachable history contained 140 commits. I inspected named files and `git show`, `git log`, `git ls-tree`, and diffs at the revisions cited below. Public GitHub REST repository, contents, tags, and releases endpoints returned HTTP 200 without credentials; the tags and releases arrays were empty. Three commit-pinned raw schema URLs (current v3, original v3, and original v2.2.1) also returned HTTP 200. These observations establish access on 2026-11-27, not a CMS promise of future availability. [Repository][repo], [API repository][api-repo], [API tags][api-tags], [API releases][api-releases].

## Governance and the lifecycle of a change

The 2019 HPT final rule established the original public disclosure program with a January 1, 2021 start. The [CY 2024 OPPS/ASC final rule][rule24], published November 22, 2023 and effective January 1, 2024, amended § 180.50: it required CMS template/data-dictionary conformance beginning **July 1, 2024**, with several added data elements beginning **January 1, 2025**. The [CY 2026 OPPS/ASC final rule][rule26], published November 25, 2025, again changed § 180.50. It set **January 1, 2026** as the effective date for its new MRF requirements but deferred enforcement of those revisions until **April 1, 2026**. The dates refer to different events and should not be collapsed into a single “version date.” [CMS implementation timeline][timeline], [CMS 2026 fact sheet][fact26].

**Documented process:** CMS proposes or finalizes policy through rulemaking and public comment, then supplies technical templates, dictionaries, examples, FAQs, webinars, and a validator. The 2024 rule explicitly says CMS would update its CSV tall, CSV wide, and JSON materials to align with the new requirements. The 2026 rule's response to implementation-time comments explains its enforcement delay. In 2026 CMS also solicited input on potential future HPT standardization through a CY 2027 request for information, which is an avenue for feedback, not an adopted schema. [2024 rule][rule24], [2026 rule][rule26], [CMS HPT overview][cms-main].

**Observed technical maintenance:** Pull requests and commits alter dictionaries, examples, schema files, and navigation between regulatory milestones. CMS's repository invites issues and discussions; its announcements category and CMS HPT page carry communications, while the CMS resources page offers email updates. These are useful discovery channels, but the reviewed sources did not specify that any one channel exhaustively announces every technical edit or that a GitHub discussion has regulatory authority. The exact internal CMS team or approval process for each technical change was not documented in the materials examined; repository authorship alone does not establish institutional authority. [Repository README][repo-readme], [discussions][discussions], [CMS resources][cms-resources].

The regulatory text has a distinct role from technical artifacts: § 180.50 establishes the obligation to use a CMS template, specifications, and dictionary; the CMS-hosted materials express its technical form. The dictionary explains meaning, formats, conditions, and allowed values; the CSV templates and JSON schema encode some of those structures; examples illustrate implementations; the validator checks a selected requirements version. **No explicit precedence rule among a dictionary, schema, example, FAQ, and validator behavior was found** in the examined sources. Apparent conflicts therefore require source-specific investigation rather than an invented hierarchy. [2024 rule][rule24], [repository README][repo-readme], [validator webinar][webinar26].

## Publication channels and artifact inventory

| Channel or artifact | Role and location | Identity and access observed |
| --- | --- | --- |
| 45 CFR Part 180 and Federal Register rules | Formal disclosure requirements and effective dates; CMS links the HPT rules from its [resources page][cms-resources]. | Rule document numbers and publication dates identify regulatory actions; they do not identify every later technical edit. [2024 rule][rule24], [2026 rule][rule26]. |
| CMS HPT overview, resources, factsheets, FAQs, webinars | Program entry point, policy explanation, implementation and enforcement guidance, and links to technical material. The resources page is a mutable index, last marked modified 2026-11-19 when inspected. | PDFs/pages have their own dates; some older guidance is expressly marked superseded. No single versioned bundle of all guidance was found. [CMS resources][cms-resources], [June 2026 FAQs][faq26]. |
| CMSgov HPT GitHub repository | CMS-linked source for MRF dictionaries, templates, JSON schema, examples, implementation timeline, and v2-to-v3 update guide. Current MRF material is under `Machine-readable file/`; earlier v2 files are under its `archive/`. | Public `master` and Git commits; no tags or releases observed. Filenames contain version labels, while ordinary branch URLs and paths can change. [Repository][repo], [archive][archive-guide], [reorganization][commit-reorg]. |
| CSV dictionary and templates | Human-readable instructions for tall and wide layouts, plus two three-row CSV templates. | Current dictionary is **v3.0**; template filenames say **V3.0.0**. The same dictionary covers two CSV layouts. [CSV dictionary][csv-dict], [tall template][csv-template]. |
| JSON dictionary and schema | Human-readable instructions plus machine-readable JSON schema; neither replaces all policy and explanatory guidance. | Current dictionary is **v3.0** and schema filename **V3.0.0**. The schema guidance attaches an implementation date. [JSON dictionary][json-dict], [schema guidance][json-schema-guide], [v3 schema][json-schema]. |
| Examples and migration guide | Illustrative files and a v2.2-to-v3.0 change explanation. Examples were revised after initial v3 publication. | Example filenames and guide title carry version references, but examples have their own revision history. [Examples overview][examples], [update guide][update-guide], [example revision][commit-examples]. |
| CMS HPT tools and validator | Operational checks of selected format/version requirements; separate from the specification repository. The online tool also provides MRF naming and TXT-file assistance. | The 2026 webinar shows selectable v3.0, archived v2.2, and archived v2.1 requirements. CMS says the validator does **not** certify full regulatory compliance. [Tool][tool], [webinar slides][webinar26]. |
| GitHub issues/discussions and CMS announcements | Public questions, clarifications, proposed ideas, and notices. | Useful signals, but individual replies and threads need attribution and do not substitute for final rules or revised official artifacts. [Discussions][discussions], [CMS overview][cms-main]. |

The repository's top-level README explicitly directs a hospital to choose CSV or JSON, read the relevant dictionary, use the corresponding template or schema and examples, and check the result with the validator. That sequence itself shows why a schema file is not a complete statement of the ecosystem. The repository also contains consumer-friendly-display material, which is outside this MRF assessment. [Repository README][repo-readme].

### Machine access and identifiers

**Observed:** The public Git repository can be cloned and read by commit. Its raw JSON schema and CSV templates are directly retrievable, while Markdown dictionaries/guides and CMS PDFs require human interpretation. A public GitHub REST call without authentication retrieved repository metadata and contents on the assessment date; direct commit-pinned raw URLs returned HTTP 200. A Git commit identifies a snapshot of the repository; a branch URL names a moving state. A versioned filename identifies an intended specification variant, but not necessarily the bytes or revision of supporting documents. [Current pinned v3 schema][json-schema], [original pinned v3 schema][json-schema-original], [pinned v2.2.1 schema][json-schema-221], [GitHub API repository][api-repo].

The examined CMS sources did not document a dedicated HPT specification API, immutable download manifest, checksum catalog, or guaranteed retention policy. Public GitHub access does not by itself settle redistribution rights; GitHub repository metadata returned no declared license for this repository. These are **unresolved rights and durability questions**, not assertions that retrieval or reuse is prohibited. The separate HPT tool repositories have their own licensing and should not be assumed to govern specification artifacts. [API repository][api-repo], [repository][repo].

## Versions, timing, and current state

The labels operate at different levels. CSV has tall/wide **template** versions; JSON has **schema** versions; dictionaries have labels such as v2.1, v2.2, and v3.0. A Git commit may revise any of these without changing a displayed version. Rule publication, rule effective date, enforcement date, template implementation date, repository commit date, and a hospital file's `last_updated_on` are separate facts. The HPT repository's earlier `VERSION.md` said `2.0.0` and was deleted in the December 2025 v3 transition; the examined repository did not state a formal versioning policy comparable to semantic versioning. [Archived schema guidance][archive-guide], [v3 transition commit][commit-v3].

| Period or state on 2026-11-27 | Confirmed technical material | Applicability evidence and qualification |
| --- | --- | --- |
| Before July 1, 2024 | Earlier regulation required a machine-readable digital file but did not require the later CMS template layout. No universal pre-template version identifier was established by this assessment. | Historical, for files created under the earlier rule. [2024 rule][rule24]. |
| July 1, 2024 through 2025 transition | Archived CSV v2.1 and v2.2 dictionaries; CSV **V2.0.0** tall/wide templates; archived JSON V2.0.0, V2.1.0, V2.2.0, V2.2.1 schemas. The JSON guidance links V2.1.0 to July 2024 and V2.2.0 to January 2025; V2.2.1 is described as an optional patch. | The 2024 rule phases in template conformance July 2024 and additional elements January 2025. An answer in a CMSgov-hosted discussion in March 2025 identified CSV template 2.0.0 and JSON schema 2.2.1 as different contemporaneous version values; the answerer's institutional role was not independently verified. These are historical requirements now, but remain relevant to old files. [2024 rule][rule24], [archive guidance][archive-guide], [version discussion][version-discussion]. |
| Published and currently applicable on 2026-11-27 | CSV/JSON **v3.0** dictionaries, CSV **V3.0.0** tall/wide templates, JSON **V3.0.0** schema, v3 examples, and the v2.2-to-v3.0 update guide on `master`. | 2026 rule effective January 1, 2026; enforcement of its revised § 180.50 provisions began April 1, 2026. Current CMS resources point to this repository. [2026 rule][rule26], [CMS fact sheet][fact26], [current repository][repo], [schema guidance][json-schema-guide]. |
| Future HPT MRF specification | **None identified** in the current HPT repository or CMS HPT resources inspected on 2026-11-27. | The CY 2027 RFI is a request for input on possible changes, not itself a new HPT MRF technical version or applicability date. Recheck this status when making later release decisions. [CMS HPT overview][cms-main], [repository][repo]. |

This inventory describes the public sources examined; it is not a guarantee that every historical file is complete or that the newest branch head is always the applicable specification. The repository contains multiple historical JSON schemas with different implementation dates. CMS's online validator explicitly offers past and current selections rather than treating the latest version as the only relevant one. [Archived schema guidance][archive-guide], [webinar slides][webinar26].

## Empirical history: how changes actually appeared

The following chronology separates a **Git commit timestamp** from an announced, effective, compliance, or enforcement date. A commit proves a change exists at that repository revision; it does not, by itself, prove the first date CMS publicly announced or required it.

| Date | Observed event and evidence | Lifecycle lesson |
| --- | --- | --- |
| 2023-11-13; 2023-11-22 | The repository's initial commit (`b365d71`) already contained CSV and JSON technical material. The CY 2024 final rule was published on November 22. [Initial commit][commit-initial], [2024 rule][rule24]. | Repository publication and rule publication are distinct events. |
| 2024-03-21 to 2024-04-05 | Commits created separately named JSON V2.0.0 and V2.1.0 schemas (`119106c`), then V2.2.0 (`6dc025a`). Further commits changed the same V2.2.0 filename through April 5, without a new version label. [Version split][commit-v2-split], [V2.2.0 creation][commit-v22], [April correction][commit-v22-correction]. | A version name is not a unique byte-level artifact identifier. V2.2.0 existed in the repository before its January 2025 implementation date. |
| 2024-07-01; 2025-01-01 | Template conformity and then additional required elements reached their phased dates. The archived JSON guidance assigns V2.1.0 to the first date and V2.2.0 to the second. [2024 rule][rule24], [archive guidance][archive-guide]. | One rule can create several implementation milestones and several relevant technical versions. |
| 2025-03-11 and 2025-03-19 | Commit `a006cda` added JSON V2.2.1. A later documentation edit changed the displayed “New” date from March 11 to March 19. CMS describes V2.2.1 as an **optional** patch to V2.2.0 that clarifies `code_information` error output; the current archive retains both. A structural comparison of the two JSON files found additions to `required` predicates in the `standard_charge_information` conditional, aside from formatting. [Patch commit][commit-v221], [date edit][commit-v221-date], [archive guidance][archive-guide], [pinned schema][json-schema-221]. | Version release wording and commit time can differ; an optional technical correction need not imply a new regulatory effective date. Its validator effect deserves separate technical testing. |
| 2025-11-25; 2025-12-02 | The CY 2026 final rule was published; commit `33833d4` then added v3 dictionaries, V3.0.0 CSV templates and JSON schema, an update guide, and examples while moving v2 material into `archive/`. [2026 rule][rule26], [v3 commit][commit-v3]. | A rule-to-artifact transition is visible, but publication is not a GitHub release or tag. The update guide supplies migration information. |
| 2025-12-04 to 2025-12-23 | CMS removed initially added v3 example files, stated that examples were forthcoming, and later added v3 examples. [Removal][commit-v3-examples-remove], [addition][commit-v3-examples-add]. | A named v3 artifact collection did not remain static or arrive as a single frozen bundle. |
| 2026-01-22; 2026-04-29; 2026-06-09 | CMS clarified CSV placeholder instructions, revised v3 examples, and standardized a JSON dictionary label, while the v3.0/V3.0.0 labels remained. [CSV clarification][commit-csv-clarify], [examples revision][commit-examples], [JSON wording][commit-json-wording]. | Supporting technical instructions and illustrations can change without a version increment. |
| 2026-11-19 | Commit `b1e7bdf` moved MRF documentation, schemas, templates, examples, and archives under `Machine-readable file/`, largely as byte-identical renames, while adding an implementation timeline and new navigation. [Reorganization][commit-reorg]. | A path on `master` is not a permanent retrieval identifier. Commit-pinned paths retain the context needed to retrieve an earlier layout, subject to continued hosting. |

These observations establish two successive transitions in detail: **JSON V2.2.0 → V2.2.1** (a versioned optional patch) and **v2.2-era materials → v3.0/V3.0.0** (a rule-linked, multi-artifact change). The V2.0.0/V2.1.0/V2.2.0 history and later v3 edits show additional variation. No formal HPT repository release notes or release archives were present; the update guide, archived README files, ordinary commits, and CMS announcements provide partial change descriptions. Absence of a release on the inspected date does not prove that CMS will never use releases. [Releases endpoint][api-releases], [update guide][update-guide], [archive guidance][archive-guide].

## Identifying the specification of a hospital MRF

For template-era MRFs, both current CSV and JSON dictionaries require a `version` data element and a `last_updated_on` date. The CSV dictionary calls `version` the template version; the JSON dictionary calls it the schema version. A March 2025 answer in the CMSgov discussion says to report the version of the **format-specific schema/template** used, explaining why the contemporaneous CSV template value could be `2.0.0` while JSON was `2.2.1`. The answerer's institutional role was not independently verified. The v3 CSV template and JSON example both encode `3.0.0`. [CSV dictionary][csv-dict], [JSON dictionary][json-dict], [version discussion][version-discussion], [v3 example][json-example].

**Limitation:** The v3 JSON schema checks `version` as a nonempty string rather than enumerating an allowed version. A file's self-reported version and update date are useful clues, not independent proof that its contents conform to that version or that the version was applicable on the file date. During transitions, regulatory effective and enforcement dates differ; older files can also predate template-version requirements. The exact interpretation of an ambiguous or incorrect version field, including whether other file clues can resolve it, requires later technical investigation. [v3 schema][json-schema], [2024 rule][rule24], [2026 rule][rule26].

## If CMS publishes a new HPT specification tomorrow

The evidence supports an **investigation sequence**, not an implementation design:

1. Check the [CMS HPT overview][cms-main], [resources page][cms-resources], rulemaking record, and repository announcements for the policy basis, proposed versus final status, and separately stated effective, compliance, and enforcement dates.
2. Inspect the [CMSgov HPT repository][repo] for changed dictionaries, templates, schema, examples, update guides, and archived materials. Compare exact commits and record the full commit hash, path, file version label, and any document revision date. A branch-head URL alone is insufficient for reproducible comparison.
3. Check whether the [official validator][tool] and its version choices have changed, while treating its output as operational evidence rather than complete legal interpretation.
4. Compare the new artifact set with the previously applicable set, flag documentation/schema/example disagreements, and establish what is published, what is currently applicable, and what is only scheduled. A version label change is neither necessary nor sufficient to detect every technical edit.

This is an evidence-informed way to investigate a future change; it does not authorize a monitoring service, artifact registry, downloader, or any particular package behavior.

## Implications and unresolved questions for `cmsmrf`

**Implications for subsequent architecture review:**

- The package will need a way to keep *specification label*, *artifact revision*, *regulatory applicability*, *format*, and *source provenance* conceptually distinct. The 2025 CSV/JSON version divergence and the same-label edits make one scalar “current version” inadequate as a complete description. This is a modeling consideration, not an approved data structure. [Version discussion][version-discussion], [CSV clarification][commit-csv-clarify].
- Reproducibility depends on more than finding the latest CMS webpage. Historical commit-pinned artifacts worked in this investigation, but the repository's untagged releases, path move, and revised examples argue for recording exact sources and retrieval evidence when later work evaluates technical content. This does not decide whether `cmsmrf` will bundle or retrieve anything. [Reorganization][commit-reorg], [v3 examples][commit-examples].
- A schema alone may omit human-readable conditions, policy qualifications, and clarification history; a validator may test only part of conformance. Later technical assessments should compare the dictionary, template/schema, examples, guidance, and validator rather than assuming perfect agreement. [Repository README][repo-readme], [archive schema guidance][archive-guide], [CMS webinar][webinar26].
- Historical and transition-era MRFs matter even after v3 became applicable. Later scope decisions must explicitly state which specification periods and formats the initial release supports. This assessment does not select them. [2024 rule][rule24], [2026 rule][rule26].

**Open lifecycle questions and limits:**

1. CMS did not publish, in the sources reviewed, a complete HPT artifact manifest, explicit hierarchy among technical sources, guaranteed update channel, changelog covering every edit, or stable versioning/retention policy. Confirming any such policy would require more direct CMS documentation or contact. [Repository][repo], [resources][cms-resources].
2. The exact CMS organizational ownership, review/approval gates, and publication criteria for technical corrections are not established by public commit authors or repository discussions. Formal rulemaking is visible; the internal technical governance is not. [2024 rule][rule24], [discussions][discussions].
3. The initial public release date of a version cannot always be inferred from its earliest Git commit. The V2.2.1 README date changed after the file was committed; no independent release record resolved the discrepancy. [Patch commit][commit-v221], [date edit][commit-v221-date].
4. The reviewed historical archive preserves several v2 artifacts, but no CMS guarantee of continued hosting, complete historical guidance, or exact preservation of every previously public byte was located. Git history permits reconstruction while it remains available; the December 2025 archive copy changed V2.0.0 CSV template line endings, illustrating why archive path and original commit are not identical notions. [Archive][archive-guide], [v3 transition][commit-v3].
5. The specification repository has no declared license in its GitHub API metadata as inspected. Public retrieval was verified, but redistribution and reuse terms for possible future package assets need separate review before any bundling decision. [Repository API][api-repo].
6. Later focused assessments may need to test schema-versus-dictionary conditional coverage, validator behavior across versions, and reliable identification of real historical MRFs. Those are substantive technical-content questions, not resolved here. No hospital MRFs were downloaded. [Archived schema guidance][archive-guide], [CMS webinar][webinar26].

## Sources and reproducibility notes

All sources below were inspected on 2026-11-27. Dates in source titles or the chronology are the sources' stated publication/revision dates or Git commit dates, not retrieval dates. Commit-pinned links identify the examined repository state; `master` and CMS webpages remain mutable. The GitHub API calls and raw URL checks were read-only and unauthenticated. No CMS source artifact or research clone was added to this package repository.

[cms-main]: https://www.cms.gov/priorities/key-initiatives/hospital-price-transparency
[cms-resources]: https://www.cms.gov/priorities/key-initiatives/hospital-price-transparency/resources
[rule24]: https://www.federalregister.gov/documents/2023/11/22/2023-24293/medicare-program-hospital-outpatient-prospective-payment-and-ambulatory-surgical-center-payment
[rule26]: https://www.federalregister.gov/documents/2025/11/25/2025-20907/medicare-program-hospital-outpatient-prospective-payment-and-ambulatory-surgical-center-payment
[fact26]: https://www.cms.gov/newsroom/fact-sheets/cy-2026-opps-ambulatory-surgical-center-final-rule-hospital-price-transparency-policy-changes
[faq26]: https://www.cms.gov/files/document/hpt-policy-faqs-june-2026.pdf
[webinar26]: https://www.cms.gov/files/document/webinar-hospital-price-transparency-cy2026-opps-asc-final-rule-slides.pdf
[tool]: https://cmsgov.github.io/hpt-tool/
[discussions]: https://github.com/CMSgov/hospital-price-transparency/discussions
[version-discussion]: https://github.com/CMSgov/hospital-price-transparency/discussions/162
[repo]: https://github.com/CMSgov/hospital-price-transparency
[repo-readme]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/README.md
[csv-dict]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/CSV/README.md
[json-dict]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/README.md
[csv-template]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/CSV/templates/V3.0.0_Tall_CSV_Format_Template.csv
[json-schema-guide]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/schemas/README.md
[json-schema]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/JSON/schemas/V3.0.0_Hospital_price_transparency_schema.json
[json-schema-original]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/33833d4c8970c649362449c04e51d620b0e2d593/documentation/JSON/schemas/V3.0.0_Hospital_price_transparency_schema.json
[json-schema-221]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/a006cda0b05e08147fa1f701da26b7cccb18c2e7/documentation/JSON/schemas/V2.2.1_Hospital_price_transparency_schema.json
[archive-guide]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/archive/documentation/JSON/schemas/v2_README.md
[timeline]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/IMPLEMENTATION_TIMELINE.md
[update-guide]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/documentation/UPDATE_GUIDE.md
[examples]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/examples/README.md
[json-example]: https://raw.githubusercontent.com/CMSgov/hospital-price-transparency/6855f04377ec6e87f88798cd618a27a826eebd2a/Machine-readable%20file/examples/JSON/v3_json_format_example.json
[commit-initial]: https://github.com/CMSgov/hospital-price-transparency/commit/b365d71d445d5df9cfd8883039a30e88d83afa62
[commit-v2-split]: https://github.com/CMSgov/hospital-price-transparency/commit/119106c0364526978764f077f5676eb3673caa67
[commit-v22]: https://github.com/CMSgov/hospital-price-transparency/commit/6dc025a613f6c30d9813496e38147494900bf04d
[commit-v22-correction]: https://github.com/CMSgov/hospital-price-transparency/commit/a7f022c053b4bb3d6c1972c03d15c0e9d13f564d
[commit-v221]: https://github.com/CMSgov/hospital-price-transparency/commit/a006cda0b05e08147fa1f701da26b7cccb18c2e7
[commit-v221-date]: https://github.com/CMSgov/hospital-price-transparency/commit/5026efa7e6c024ddca93ed5eecdaf62f6f151694
[commit-v3]: https://github.com/CMSgov/hospital-price-transparency/commit/33833d4c8970c649362449c04e51d620b0e2d593
[commit-v3-examples-remove]: https://github.com/CMSgov/hospital-price-transparency/commit/457c8dc402f8ad3a2fc14bbac65e26ef7c01fd4a
[commit-v3-examples-add]: https://github.com/CMSgov/hospital-price-transparency/commit/660c0cc30a1ead16e8619710a2277d21fe0cfff8
[commit-csv-clarify]: https://github.com/CMSgov/hospital-price-transparency/commit/172004424cd9fa1cfc56581578d26be9e8e8f80b
[commit-examples]: https://github.com/CMSgov/hospital-price-transparency/commit/064da9ffb695158262b93f7a3ca41bfe08007ab5
[commit-json-wording]: https://github.com/CMSgov/hospital-price-transparency/commit/5333564a710f80d7740180b9ffab8dbdcba9b502
[commit-reorg]: https://github.com/CMSgov/hospital-price-transparency/commit/b1e7bdf9656d416e6709e24883b1a9578a730f1b
[api-repo]: https://api.github.com/repos/CMSgov/hospital-price-transparency
[api-tags]: https://api.github.com/repos/CMSgov/hospital-price-transparency/tags
[api-releases]: https://api.github.com/repos/CMSgov/hospital-price-transparency/releases
